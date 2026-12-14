import 'dart:async';

import '../../wanted/wanted_screens.dart';
import '../../messaging/application/cloud_messaging_store.dart';
import '../../../core/widgets/loading_surface.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../../../core/widgets/v2_components.dart';
import '../../account/presentation/account_screens.dart';
import '../../account/application/account_store.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../../marketplace/presentation/item_detail_screen.dart';
import '../../marketplace/presentation/saved_listings_screen.dart';
import '../../marketplace/presentation/widgets/listing_cards.dart';
import '../../marketplace/presentation/widgets/listing_shelf.dart';
import '../../messaging/application/messaging_store.dart';
import '../../safety/application/report_store.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.messagingStore,
    required this.reportStore,
    required this.onSearchTap,
  });

  final MarketplaceStore store;
  final MessagingStore messagingStore;
  final ReportStore reportStore;
  final ValueChanged<String> onSearchTap;

  void _openDetail(
    BuildContext context,
    Listing listing, {
    bool spotlight = false,
    String? tag,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailScreen(
          listing: listing,
          coverTag: spotlight ? 'spotlight-${listing.id}' : tag,
          store: store,
          messagingStore: messagingStore,
          reportStore: reportStore,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final featured = store.homePage;
        final slides = featured.take(5).toList();
        final picks = store.forYou.take(4).toList();
        final cards = featured.where((i) => !picks.contains(i)).toList();
        void open(Listing item, String tag) =>
            _openDetail(context, item, tag: tag);
        return RefreshIndicator(
          onRefresh: store.sync,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            children: [
              V2Heading(
                title: 'Khám phá',
                eyebrow: 'RELOOP / CHỢ CAMPUS',
                trailing: IconButton.filled(
                  tooltip: 'Tìm kiếm',
                  onPressed: () => onSearchTap('Tất cả'),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.mint,
                    foregroundColor: AppColors.forest,
                  ),
                  icon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 18),
              if (slides.isEmpty && store.busy && !store.syncFailed) ...[
                const LoadingSurface(height: 196),
                const SizedBox(height: 20),
              ],
              if (slides.isNotEmpty) ...[
                _Spotlight(
                  slides: slides,
                  onTap: (item) => _openDetail(context, item, spotlight: true),
                ),
                const SizedBox(height: 20),
              ],
              if (messagingStore is CloudMessagingStore)
                WantedEntry(
                  store,
                  actions: (chat: messagingStore, reports: reportStore),
                ),
              Text(
                'Lướt theo danh mục',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final (label, category, color) in const [
                    ('Tất cả', 'Tất cả', AppColors.lime),
                    ('Nội thất', 'Nội thất', AppColors.mint),
                    ('Sách', 'Sách', AppColors.lavender),
                    ('Di chuyển', 'Di chuyển', AppColors.coral),
                    ('Điện tử', 'Điện tử', AppColors.mint),
                    ('Thời trang', 'Thời trang', AppColors.lavender),
                  ])
                    ActionChip(
                      onPressed: () => onSearchTap(category),
                      backgroundColor: color,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 7,
                      ),
                      label: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      store.personalized ? 'Dành cho bạn' : 'Tin mới nhất',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cá nhân hóa',
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      showDragHandle: true,
                      useSafeArea: true,
                      isScrollControlled: true,
                      builder: (_) => _DiscoverySettings(store),
                    ),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              if (store.discoveryFailed || store.popularFailed)
                TextButton.icon(
                  onPressed: store.startDiscovery,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Thử lại đồng bộ gợi ý'),
                ),
              if (store.personalized)
                Text(
                  store.hasInterests
                      ? 'Từ hoạt động của bạn trên ReLoop'
                      : 'Tin mới nhất khi chưa có sở thích',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: 10),
              if (picks.isNotEmpty) ...[
                for (var i = 0; i < picks.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var j = i; j < i + 2; j++) ...[
                          if (j > i) const SizedBox(width: 12),
                          Expanded(
                            child: j >= picks.length
                                ? const SizedBox.shrink()
                                : ListingGridCard(
                                    listing: picks[j],
                                    store: store,
                                    coverTag: 'pick-${picks[j].id}',
                                    onTap: () =>
                                        open(picks[j], 'pick-${picks[j].id}'),
                                  ),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (store.personalized)
                  ListingShelf(
                    title: 'Vừa xem',
                    items: store.recent,
                    store: store,
                    onOpen: open,
                    empty: 'Mở một món đồ để xem lại tại đây.',
                  ),
                ListingShelf(
                  title: 'Đồ miễn phí',
                  items: store.freeItems,
                  store: store,
                  onOpen: open,
                  empty: 'Chưa có món được tặng.',
                ),
                ListingShelf(
                  title: 'Đang được quan tâm',
                  items: store.popular.take(10).toList(),
                  store: store,
                  onOpen: open,
                  empty: 'Chưa có lượt xem từ cộng đồng.',
                ),
              ],
              if (cards.isNotEmpty)
                SectionHeader(
                  title: 'Tin khác',
                  action: 'Xem thêm →',
                  onAction: () => onSearchTap('Tất cả'),
                ),
              if (store.feedFailed ||
                  store.syncFailed ||
                  picks.isEmpty && !store.busy)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Icon(
                          store.feedFailed || store.syncFailed
                              ? Icons.cloud_off_outlined
                              : Icons.eco_outlined,
                          size: 32,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          store.feedFailed || store.syncFailed
                              ? 'Chưa tải được bảng tin. Kiểm tra kết nối rồi thử lại.'
                              : 'Chưa có tin công khai. Bạn có thể đăng món đầu tiên ở tab Tạo tin.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton.icon(
                          onPressed: store.sync,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (picks.isEmpty && store.busy && !store.syncFailed)
                const Row(
                  children: [
                    Expanded(child: LoadingSurface()),
                    SizedBox(width: 12),
                    Expanded(child: LoadingSurface()),
                  ],
                ),
              for (var i = 0; i < cards.length; i += 2) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var j = i; j < i + 2; j++) ...[
                      if (j > i) const SizedBox(width: 12),
                      Expanded(
                        child: j < cards.length
                            ? ListingGridCard(
                                listing: cards[j],
                                store: store,
                                onTap: () => _openDetail(context, cards[j]),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (store.busy && picks.isNotEmpty)
                const LinearProgressIndicator()
              else if (store.hasMoreHome && !store.feedFailed)
                OutlinedButton(
                  onPressed: store.nextHome,
                  child: const Text('Tải thêm tin'),
                ),
              Wrap(
                spacing: 12,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.favorite_border_rounded, size: 18),
                    label: const Text('Đồ đã lưu'),
                    onPressed: () => openAccountPage(
                      context,
                      SavedListingsScreen(
                        store: store,
                        messagingStore: messagingStore,
                        reportStore: reportStore,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => openAccountPage(
                      context,
                      NotificationsScreen(
                        chat: messagingStore,
                        market: store,
                        reports: reportStore,
                      ),
                    ),
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      size: 18,
                    ),
                    label: ListenableBuilder(
                      listenable: Listenable.merge([
                        messagingStore,
                        AccountStore.instance,
                      ]),
                      builder: (_, _) => Text(
                        AccountStore.instance.messages &&
                                messagingStore.alerts.isNotEmpty
                            ? 'Thông báo (${messagingStore.alerts.length})'
                            : 'Thông báo',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _Spotlight extends StatefulWidget {
  const _Spotlight({required this.slides, required this.onTap});
  final List<Listing> slides;
  final ValueChanged<Listing> onTap;
  @override
  State<_Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends State<_Spotlight> with WidgetsBindingObserver {
  final pages = PageController(keepPage: false);
  int index = 0;
  int direction = 1;
  Timer? timer;
  bool enabled = false, foreground = true, dragging = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    enabled =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context) &&
        (ModalRoute.isCurrentOf(context) ?? true);
    schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    schedule();
  }

  @override
  void didUpdateWidget(_Spotlight old) {
    super.didUpdateWidget(old);
    if (old.slides.length != widget.slides.length) {
      index = index.clamp(0, widget.slides.length - 1);
      schedule();
    }
  }

  void schedule() {
    timer?.cancel();
    if (!enabled || !foreground || dragging || widget.slides.length < 2) return;
    timer = Timer(const Duration(seconds: 5), () {
      if (!mounted || !pages.hasClients) return;
      if (pages.position.isScrollingNotifier.value) {
        schedule();
        return;
      }
      if (index == 0) direction = 1;
      if (index == widget.slides.length - 1) direction = -1;
      pages.animateToPage(
        index + direction,
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeInOutCubic,
      );
      schedule();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.forest,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => widget.onTap(widget.slides[index]),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CHÀO BẠN!',
                    style: TextStyle(
                      color: AppColors.lime,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Đồ hay quanh bạn.',
                    style: TextStyle(
                      color: AppColors.cream,
                      fontSize: 28,
                      height: 1.14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Sắm vừa đủ.\nDùng lâu hơn.',
                    style: TextStyle(color: AppColors.cream, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: (MediaQuery.sizeOf(context).width * .36).clamp(
                86.0,
                155.0,
              ),
              child: AspectRatio(
                aspectRatio: .8,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: Listener(
                    onPointerDown: (_) {
                      dragging = true;
                      schedule();
                    },
                    onPointerUp: (_) {
                      dragging = false;
                      schedule();
                    },
                    onPointerCancel: (_) {
                      dragging = false;
                      schedule();
                    },
                    child: PageView.builder(
                      controller: pages,
                      itemCount: widget.slides.length,
                      onPageChanged: (i) {
                        if (i < widget.slides.length) {
                          index = i;
                        }
                      },
                      itemBuilder: (context, i) {
                        final item = widget.slides[i];
                        return Semantics(
                          label: item.title,
                          child: Hero(
                            tag: 'spotlight-${item.id}',
                            child: ProductPhoto(
                              imageUrl: item.thumbnail,
                              borderRadius: 0,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DiscoverySettings extends StatelessWidget {
  const _DiscoverySettings(this.store);
  final MarketplaceStore store;
  Future<void> _change(
    BuildContext context,
    bool enabled, {
    bool clear = false,
  }) async {
    if (clear || !enabled) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(clear ? 'Xóa lịch sử?' : 'Tắt cá nhân hóa?'),
          content: const Text(
            'Lịch sử xem và tín hiệu gợi ý sẽ bị xóa trên các thiết bị của tài khoản này. Đồ đã lưu, giao dịch và tổng lượt xem cộng đồng vẫn được giữ.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(clear ? 'Xóa' : 'Tắt và xóa'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    final success = await store.resetDiscovery(enabled);
    if (!context.mounted || !success) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          clear
              ? 'Đã xóa lịch sử gợi ý'
              : enabled
              ? 'Đã bật cá nhân hóa'
              : 'Đã tắt cá nhân hóa và xóa lịch sử',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
      child: ListenableBuilder(
        listenable: store,
        builder: (ctx, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cá nhân hóa', style: Theme.of(ctx).textTheme.headlineMedium),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Gợi ý theo sở thích'),
              value: store.personalized,
              onChanged: store.historyReady && !store.changingDiscovery
                  ? (v) => _change(ctx, v)
                  : null,
            ),
            const Text(
              'ReLoop dùng lượt xem, tìm kiếm, lưu món, đề nghị và giao dịch hoàn tất để sắp xếp gợi ý riêng. Khi tắt, ứng dụng ngừng ghi các hoạt động này cho gợi ý.',
            ),
            if (store.changingDiscovery) const LinearProgressIndicator(),
            if (store.discoveryFailed || !store.historyReady)
              TextButton(
                onPressed: store.startDiscovery,
                child: const Text('Chưa đồng bộ được. Thử lại'),
              ),
            if (store.personalized)
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _change(ctx, true, clear: true),
                label: const Text('Xóa lịch sử'),
              ),
          ],
        ),
      ),
    ),
  );
}
