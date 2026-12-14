import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;

import '../../../core/firebase/firebase_session.dart';
import '../auth/presentation/login_screen.dart';
import '../wanted/wanted.dart';
import '../wanted/wanted_screens.dart';
import '../deals/green.dart';
import '../deals/deal_repository.dart';
import '../deals/deal_screens.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../account/application/account_store.dart';
import '../account/data/account_documents.dart';
import '../marketplace/data/discovery_repository.dart';
import '../marketplace/domain/marketplace_models.dart';
import '../safety/data/firebase_report_repository.dart';
import '../home/presentation/home_screen.dart';
import '../listing/presentation/create_listing_screen.dart';
import '../marketplace/application/marketplace_store.dart';
import '../messaging/application/messaging_store.dart';
import '../messaging/application/cloud_messaging_store.dart';
import '../messaging/presentation/conversation_list_screen.dart';
import '../profile/presentation/profile_screen.dart';
import '../safety/application/report_store.dart';
import '../search/presentation/search_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.uid});

  final String uid;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  late final deals = DealRepository(widget.uid);
  StreamSubscription<List<Deal>>? _updates;
  final _versions = <String, int>{};
  bool _started = false;
  List<Deal> _latestDeals = const [];
  final _recorded = <String, int>{};
  void _scoreDeals() {
    if (!_marketplaceStore.personalized) return;
    for (final d in _latestDeals) {
      if (_recorded[d.id] == d.rev) continue;
      _recorded[d.id] = d.rev;
      if (d.buyer != widget.uid ||
          !(d.state.success || d.state == DealState.offered)) {
        continue;
      }
      final at = d.date('at');
      if (at != null) {
        _marketplaceStore.recordDeal(
          id: d.id,
          listing: d.data['listing'],
          title: d.title,
          at: at,
          complete: d.state.success,
        );
      }
    }
  }

  int _greenTotal = 0;
  Future<void> _syncGreen(GreenProgress progress) async {
    if (progress.points <= _greenTotal) return;
    _greenTotal = progress.points;
    try {
      await GreenBoard(widget.uid, deals.db).reconcile(progress);
    } catch (_) {
      _greenTotal = 0; // Retry on reconnect or from the ranking screen.
    }
  }

  void _changed(List<Deal> rows) {
    if (!mounted) return;
    _latestDeals = rows;
    unawaited(_syncGreen(GreenProgress(widget.uid, rows)));
    _scoreDeals();
    final account = AccountStore.instance;
    Deal? latest;
    for (final d in rows) {
      if (_started && _versions[d.id] != d.rev && d.actor != widget.uid) {
        final enabled =
            d.state.pending ||
                d.state == DealState.rejected ||
                d.state == DealState.accepted
            ? account.extraNotifications['offers'] ?? true
            : d.state.success
            ? account.extraNotifications['completed'] ?? true
            : account.reminders;
        if (enabled) latest ??= d;
      }
      _versions[d.id] = d.rev;
    }
    _started = true;
    final change = latest;
    if (change == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${change.title} · ${change.state.label}'),
          action: SnackBarAction(
            label: 'Xem',
            onPressed: () {
              if (mounted) openDeal(context, deals, change.id);
            },
          ),
        ),
      );
  }

  Seller _currentSeller() {
    final profile = AccountStore.instance.publicProfile;
    return Seller(
      id: widget.uid,
      displayName: profile.displayName,
      initials: profile.displayName.characters.first,
      university: profile.university,
      memberSince: DateTime.now().year,
      rating: 0,
      transactionCount: 0,
      responseRate: 0,
      verified: profile.studentVerified,
      avatarUrl: profile.avatarUrl,
    );
  }

  late final MarketplaceStore _marketplaceStore = MarketplaceStore(
    null,
    seller: _currentSeller,
    documents: AccountDocuments(widget.uid),
    discovery: DiscoveryRepository(widget.uid),
  );
  late final MessagingStore _messagingStore = CloudMessagingStore(widget.uid);
  late final ReportStore _reportStore = ReportStore(
    repository: FirebaseReportRepository(),
  );

  late final List<Widget> _pages = [
    HomeScreen(
      store: _marketplaceStore,
      messagingStore: _messagingStore,
      reportStore: _reportStore,
      onSearchTap: (category) {
        _marketplaceStore.resetSearchAndFilters();
        _marketplaceStore.setCategory(category);
        setState(() => _currentIndex = 1);
      },
    ),
    SearchScreen(
      store: _marketplaceStore,
      messagingStore: _messagingStore,
      reportStore: _reportStore,
    ),
    CreateListingScreen(store: _marketplaceStore),
    ConversationListScreen(
      messagingStore: _messagingStore,
      marketplaceStore: _marketplaceStore,
      reportStore: _reportStore,
    ),
    ProfileScreen(
      store: _marketplaceStore,
      messagingStore: _messagingStore,
      reportStore: _reportStore,
    ),
  ];

  StreamSubscription? _suspension;
  @override
  void initState() {
    super.initState();
    _suspension = FirebaseFirestore.instance
        .collection('suspensions')
        .doc(widget.uid)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (doc) async {
            if (!mounted ||
                doc.metadata.isFromCache ||
                doc.data()?['locked'] != true) {
              return;
            }
            await FirebaseSession().signOut();
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              (_) => false,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Tài khoản đã bị tạm khóa.')),
            );
          },
          onError: (Object error) =>
              debugPrint('Không tải được trạng thái tài khoản.'),
        );
    _marketplaceStore
      ..addListener(_scoreDeals)
      ..startDiscovery()
      ..requireCatalog();
    final wanted = WantedStore(widget.uid);
    _needs = wanted.watch(mine: true).listen((rows) {
      _requests = rows;
      _checkWanted();
    }, onError: (Object e) => debugPrint('Wanted: $e'));
    _incoming = wanted.offers(true).listen((rows) {
      _suggestions = rows;
      _checkWanted();
    }, onError: (Object e) => debugPrint('Suggestions: $e'));
    _marketplaceStore.addListener(_checkWanted);
    _updates = deals.inbox().listen(
      _changed,
      onError: (Object error) => debugPrint("Deal updates: $error"),
    );
    _messagingStore.notices.addListener(_showNotice);
    unawaited(
      _marketplaceStore.sync().then((_) {
        if (mounted) _marketplaceStore.followOwnedListings();
      }),
    );
  }

  StreamSubscription<List<Want>>? _needs;
  StreamSubscription<List<RowData>>? _incoming;
  List<Want> _requests = [];
  List<RowData> _suggestions = [];
  final _since = DateTime.now();
  final _shown = <String>{};
  void _checkWanted() {
    if (!mounted ||
        !(AccountStore.instance.extraNotifications['suggestions'] ?? true)) {
      return;
    }
    final items = _marketplaceStore.listings;
    for (final w in _requests.where((w) => w.active)) {
      final sent = proposed(w, _suggestions);
      for (final l in items) {
        if (!w.accepts(l)) continue;
        final key = itemKey(l);
        final manual = sent.contains(key);
        if (manual) {
          final row = _suggestions.firstWhere(
            (o) =>
                o['want'] == w.id &&
                o['listing'] == l.id &&
                o['seller'] == l.seller.id,
          );
          if (row['at'] == null || !row['at'].toDate().isAfter(_since)) {
            continue;
          }
        } else if (!l.createdAt.isAfter(_since) || !w.matches(l)) {
          continue;
        }
        if (!_shown.add('${w.id}/${w.rev}/$key/$manual')) continue;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !w.active) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                manual
                    ? 'Có người giới thiệu ${l.title}'
                    : 'Có món phù hợp với ${w.title}',
              ),
              action: SnackBarAction(
                label: 'Xem',
                onPressed: () {
                  if (mounted) {
                    openWantedDetail(context, _marketplaceStore, w, (
                      chat: _messagingStore,
                      reports: _reportStore,
                    ));
                  }
                },
              ),
            ),
          );
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    }
  }

  void _showNotice() {
    final notice = _messagingStore.notices.value;
    if (!mounted || notice == null) return;
    final account = AccountStore.instance;
    final enabled = switch (notice.kind) {
      NoticeKind.message => account.messages,
      NoticeKind.completed => account.extraNotifications['completed'] ?? true,
      NoticeKind.meeting => account.reminders,
    };
    if (!enabled) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(notice.text),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  void dispose() {
    _suspension?.cancel();
    _needs?.cancel();
    _incoming?.cancel();
    _marketplaceStore.removeListener(_checkWanted);
    _updates?.cancel();
    _messagingStore.notices.removeListener(_showNotice);
    _marketplaceStore.dispose();
    _messagingStore.dispose();
    _reportStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _currentIndex,
      children: [
        for (final (index, page) in _pages.indexed)
          HeroMode(
            enabled:
                index == _currentIndex &&
                !MediaQuery.disableAnimationsOf(context),
            child: TickerMode(enabled: index == _currentIndex, child: page),
          ),
      ],
    ),
    bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : ColoredBox(
            color: AppColors.forest,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(5, 5, 5, 5),
                child: Row(
                  children: [
                    for (final (index, (icon, label)) in const [
                      (Icons.home_outlined, 'Khám phá'),
                      (Icons.search_rounded, 'Tìm kiếm'),
                      (Icons.add_rounded, 'Tạo tin'),
                      (Icons.chat_bubble_outline_rounded, 'Trò chuyện'),
                      (Icons.person_outline_rounded, 'Hồ sơ'),
                    ].indexed)
                      Expanded(
                        child: ListenableBuilder(
                          listenable: _messagingStore,
                          builder: (context, _) => CampusTab(
                            count: index == 3
                                ? _messagingStore.alerts.length
                                : 0,
                            icon: icon,
                            label: label,
                            selected: index == _currentIndex,
                            create: index == 2,
                            onTap: () {
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(() => _currentIndex = index);
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
  );
}

class CampusTab extends StatelessWidget {
  const CampusTab({
    super.key,
    required this.count,
    required this.icon,
    required this.label,
    required this.selected,
    required this.create,
    required this.onTap,
  });

  final int count;
  final IconData icon;
  final String label;
  final bool selected;
  final bool create;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final highlighted = selected || create;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 30,
                  decoration: ShapeDecoration(
                    color: create
                        ? AppColors.coral
                        : selected
                        ? AppColors.lime
                        : Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  child: Badge.count(
                    count: count,
                    isLabelVisible: count > 0,
                    child: Center(
                      child: Icon(
                        icon,
                        size: 22,
                        color: highlighted ? AppColors.forest : AppColors.cream,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.lime : AppColors.cream,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
