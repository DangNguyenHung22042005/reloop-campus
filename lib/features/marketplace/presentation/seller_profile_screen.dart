import '../../../core/theme/appearance.dart';
import '../../../core/widgets/loading_surface.dart';
import '../../deals/deal_screens.dart';
import '../../safety/domain/report_models.dart';
import '../../safety/presentation/report_screen.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../../../core/widgets/v2_components.dart';
import '../../account/data/firebase_account_profile_repository.dart';
import '../../account/domain/account_profile.dart';
import '../../messaging/application/messaging_store.dart';
import '../../safety/application/report_store.dart';
import '../application/marketplace_store.dart';
import '../domain/marketplace_models.dart';
import 'item_detail_screen.dart';
import 'widgets/listing_cards.dart';

class SellerProfileScreen extends StatelessWidget {
  const SellerProfileScreen({
    super.key,
    required this.seller,
    required this.store,
    this.messagingStore,
    this.reportStore,
  });

  final Seller seller;
  final MarketplaceStore store;
  final MessagingStore? messagingStore;
  final ReportStore? reportStore;

  @override
  Widget build(BuildContext context) {
    if (!seller.id.startsWith('seller-')) {
      return _PublicSellerScreen(
        uid: seller.id,
        reportStore: reportStore,
        store: store,
        listings: () => _publicListings(context),
      );
    }
    final listings = store.listingsBySeller(seller.id);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                ),
                Expanded(
                  child: Text(
                    'Hồ sơ người bán',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => DemoNotice.show(context),
                  icon: const Icon(Icons.more_horiz_rounded),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.blue, AppColors.green],
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  seller.initials,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              seller.displayName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (seller.verified) ...[
              const SizedBox(height: 8),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: context.panel(AppColors.greenSoft),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'Sinh viên đã xác minh',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: context.positive,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '${seller.university} · Thành viên từ ${seller.memberSince}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: _SellerStat(
                    value: seller.rating
                        .toStringAsFixed(1)
                        .replaceAll('.', ','),
                    label: 'Đánh giá',
                  ),
                ),
                Expanded(
                  child: _SellerStat(
                    value: '${seller.transactionCount}',
                    label: 'Giao dịch',
                  ),
                ),
                Expanded(
                  child: _SellerStat(
                    value: '${seller.responseRate}%',
                    label: 'Phản hồi',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 18),
            Text(
              'Huy hiệu tin cậy',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _TrustBadge(
                    icon: Icons.shield_outlined,
                    label: 'Email trường',
                    color: context.palette.primary,
                    background: context.panel(AppColors.blueSoft),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _TrustBadge(
                    icon: Icons.check_rounded,
                    label: 'Giao dịch tốt',
                    color: context.positive,
                    background: context.panel(AppColors.greenSoft),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _TrustBadge(
                    icon: Icons.star_border_rounded,
                    label: 'Được yêu thích',
                    color: AppColors.amber,
                    background: context.panel(AppColors.amberSoft),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            Text(
              'Đánh giá gần đây',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '“Giao đúng hẹn, món đồ đúng mô tả.”',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Minh Anh · ⭐⭐⭐⭐⭐',
                    style: TextStyle(
                      fontSize: 10,
                      color: context.palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Tin đang đăng',
              action: '${listings.length} món',
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: listings.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 22,
                childAspectRatio: .69,
              ),
              itemBuilder: (_, index) {
                final listing = listings[index];
                return ListingGridCard(
                  listing: listing,
                  store: store,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(
                        listing: listing,
                        store: store,
                        messagingStore: messagingStore,
                        reportStore: reportStore,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _publicListings(BuildContext context) => [
    for (final listing in store.listingsBySeller(seller.id))
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ListingListCard(
          listing: listing,
          store: store,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ItemDetailScreen(
                listing: listing,
                store: store,
                messagingStore: messagingStore,
                reportStore: reportStore,
              ),
            ),
          ),
        ),
      ),
  ];
}

class _PublicSellerScreen extends StatefulWidget {
  const _PublicSellerScreen({
    required this.uid,
    required this.listings,
    required this.reportStore,
    required this.store,
  });

  final String uid;
  final ReportStore? reportStore;
  final List<Widget> Function() listings;
  final MarketplaceStore store;

  @override
  State<_PublicSellerScreen> createState() => _PublicSellerScreenState();
}

class _PublicSellerScreenState extends State<_PublicSellerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.store.requireCatalog();
    });
  }

  late Future<PublicAccountProfile?> _profile = _load();

  Future<PublicAccountProfile?> _load() =>
      FirebaseAccountProfileRepository().loadPublic(widget.uid);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.panel(AppColors.lavenderPaper),
    appBar: AppBar(
      title: const Text('Hồ sơ người bán'),
      actions: [
        if (widget.reportStore != null &&
            widget.store.currentSeller.id != widget.uid)
          IconButton(
            tooltip: 'Báo cáo người bán',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReportScreen(
                  store: widget.reportStore!,
                  targetType: ReportTargetType.user,
                  targetId: widget.uid,
                  targetLabel: 'Người bán',
                ),
              ),
            ),
          ),
      ],
    ),
    body: FutureBuilder<PublicAccountProfile?>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: LoadingSurface(height: 200),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: OutlinedButton(
              onPressed: () => setState(() => _profile = _load()),
              child: const Text('Thử tải lại hồ sơ'),
            ),
          );
        }
        final profile =
            snapshot.data ??
            const PublicAccountProfile(displayName: 'Thành viên ReLoop');
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: V2Avatar(
                label: profile.displayName,
                imageUrl: profile.avatarUrl,
                size: 76,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              profile.displayName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (profile.university.isNotEmpty)
              Text(profile.university, textAlign: TextAlign.center),
            if (profile.studentVerified)
              const Center(
                child: V2Pill(
                  label: 'Sinh viên đã xác minh',
                  color: AppColors.mint,
                ),
              ),
            const SizedBox(height: 20),
            PublicRating(widget.uid),
            const SectionHeader(title: 'Tin đang đăng'),
            ListenableBuilder(
              listenable: widget.store,
              builder: (_, _) {
                final cards = widget.listings();
                return Column(
                  children: [
                    if (widget.store.fetching) const LinearProgressIndicator(),
                    if (widget.store.feedFailed)
                      TextButton(
                        onPressed: widget.store.sync,
                        child: const Text('Tải lại tin của người bán'),
                      )
                    else if (cards.isEmpty && !widget.store.busy)
                      const Text('Người bán chưa có tin đang hiển thị.'),
                    ...cards,
                  ],
                );
              },
            ),
          ],
        );
      },
    ),
  );
}

class _SellerStat extends StatelessWidget {
  const _SellerStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: context.palette.onSurface,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: context.palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TrustBadge extends StatelessWidget {
  const _TrustBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 94),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 12),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
