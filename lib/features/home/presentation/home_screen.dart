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
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailScreen(
          listing: listing,
          coverTag: spotlight ? 'spotlight-${listing.id}' : null,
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
        final spotlight = featured.isEmpty ? null : featured.first;
        final cards = featured;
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
              if (spotlight == null && store.busy && !store.syncFailed) ...[
                const LoadingSurface(height: 196),
                const SizedBox(height: 20),
              ],
              if (spotlight != null) ...[
                _Spotlight(
                  listing: spotlight,
                  onTap: () => _openDetail(context, spotlight, spotlight: true),
                ),
                const SizedBox(height: 20),
              ],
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
              const SizedBox(height: 12),
              SectionHeader(
                title: 'Mới lên kệ',
                action: 'Xem thêm →',
                onAction: () => onSearchTap('Tất cả'),
              ),
              if (store.feedFailed ||
                  store.syncFailed ||
                  cards.isEmpty && !store.busy)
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
              if (cards.isEmpty && store.busy && !store.syncFailed)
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
              if (store.busy && cards.isNotEmpty)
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

class _Spotlight extends StatelessWidget {
  const _Spotlight({required this.listing, required this.onTap});

  final Listing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.forest,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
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
                child: Hero(
                  tag: 'spotlight-${listing.id}',
                  child: ProductPhoto(
                    imageUrl: listing.thumbnail,
                    borderRadius: 17,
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
