import '../../account/presentation/account_screens.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../../messaging/application/messaging_store.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../../marketplace/presentation/item_detail_screen.dart';
import '../../marketplace/presentation/saved_listings_screen.dart';
import '../../marketplace/presentation/widgets/listing_cards.dart';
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
  final VoidCallback onSearchTap;

  void _openDetail(BuildContext context, Listing listing) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailScreen(
          listing: listing,
          store: store,
          messagingStore: messagingStore,
          reportStore: reportStore,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: store,
        builder: (_, _) {
          final visible = store.selectedCategory == 'Tất cả'
              ? store.featuredListings
              : store.listings
                    .where(
                      (listing) => listing.category == store.selectedCategory,
                    )
                    .toList();
          final near = visible.take(2).toList();
          final recommended = visible.length > 2
              ? visible[2]
              : store.listings.first;
          return RefreshIndicator(
            onRefresh: () async =>
                Future<void>.delayed(const Duration(milliseconds: 450)),
            color: AppColors.blue,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ReLoop Campus',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Xin chào Linh, hôm nay bạn cần gì?',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đã lưu',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SavedListingsScreen(
                            store: store,
                            messagingStore: messagingStore,
                            reportStore: reportStore,
                          ),
                        ),
                      ),
                      icon: const Icon(
                        Icons.favorite_border_rounded,
                        color: AppColors.navy,
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          openAccountPage(context, const NotificationsScreen()),
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                InkWell(
                  onTap: onSearchTap,
                  borderRadius: BorderRadius.circular(16),
                  child: IgnorePointer(
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded),
                        suffixIcon: Icon(
                          Icons.tune_rounded,
                          color: AppColors.blue,
                        ),
                        hintText: 'Tìm kiếm đồ dùng trong trường',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Tất cả', 'Sách', 'Điện tử', 'Nội thất'].map((
                      category,
                    ) {
                      final selected = store.selectedCategory == category;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: selected,
                          onSelected: (_) => store.setCategory(category),
                          showCheckmark: false,
                          selectedColor: AppColors.blue,
                          backgroundColor: Colors.white,
                          side: selected
                              ? BorderSide.none
                              : const BorderSide(color: AppColors.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(99),
                          ),
                          label: Text(category),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : AppColors.muted,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                SectionHeader(
                  title: 'Gần bạn',
                  action: 'Xem tất cả',
                  onAction: onSearchTap,
                ),
                const SizedBox(height: 8),
                if (near.isEmpty)
                  _InlineEmpty(onReset: () => store.setCategory('Tất cả'))
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var index = 0; index < 2; index++) ...[
                        if (index < near.length)
                          Expanded(
                            child: ListingGridCard(
                              listing: near[index],
                              store: store,
                              onTap: () => _openDetail(context, near[index]),
                            ),
                          )
                        else
                          const Expanded(child: SizedBox()),
                        if (index == 0) const SizedBox(width: 14),
                      ],
                    ],
                  ),
                const SizedBox(height: 28),
                const SectionHeader(title: 'Dành cho bạn'),
                const SizedBox(height: 8),
                ListingListCard(
                  listing: recommended,
                  store: store,
                  onTap: () => _openDetail(context, recommended),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_off_rounded, color: AppColors.blue),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Chưa có món đồ nổi bật trong danh mục này.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          TextButton(onPressed: onReset, child: const Text('Đặt lại')),
        ],
      ),
    );
  }
}
