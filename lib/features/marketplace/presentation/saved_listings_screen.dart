import '../../../core/theme/appearance.dart';
import '../../../core/widgets/loading_surface.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../messaging/application/messaging_store.dart';
import '../../safety/application/report_store.dart';
import '../application/marketplace_store.dart';
import 'item_detail_screen.dart';
import 'widgets/listing_cards.dart';

class SavedListingsScreen extends StatefulWidget {
  const SavedListingsScreen({
    super.key,
    required this.store,
    required this.messagingStore,
    required this.reportStore,
  });

  final MarketplaceStore store;
  final MessagingStore messagingStore;
  final ReportStore reportStore;

  @override
  State<SavedListingsScreen> createState() => _SavedState();
}

class _SavedState extends State<SavedListingsScreen> {
  int _limit = MarketplaceStore.pageSize;
  MarketplaceStore get store => widget.store;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) store.requireCatalog();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: store,
          builder: (_, _) {
            final all = store.savedListings;
            final listings = all.take(_limit).toList();
            final missing = store.unavailableSavedIds;
            return RefreshIndicator(
              onRefresh: store.sync,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 20,
                            ),
                          ),
                          Text(
                            'Đã lưu',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: store.sync,
                            tooltip: "Tải lại",
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (store.busy)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: LoadingSurface(height: 108),
                      ),
                    ),
                  if (store.syncFailed || store.feedFailed)
                    SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: store.sync,
                        child: const Text('Chưa tải được đồ đã lưu. Thử lại'),
                      ),
                    ),
                  if (listings.isEmpty &&
                      missing.isEmpty &&
                      !store.busy &&
                      !store.more &&
                      !store.syncFailed &&
                      !store.feedFailed)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptySaved(onBack: () => Navigator.pop(context)),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(22, 2, 22, 18),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          '${all.length} món đang hiển thị',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
                      sliver: SliverGrid.builder(
                        itemCount: listings.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 24,
                              childAspectRatio: .68,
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
                                  messagingStore: widget.messagingStore,
                                  reportStore: widget.reportStore,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  if (all.length > _limit)
                    SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: () =>
                            setState(() => _limit += MarketplaceStore.pageSize),
                        child: const Text('Tải thêm đồ đã lưu'),
                      ),
                    ),
                  SliverList.builder(
                    itemCount: missing.length,
                    itemBuilder: (_, i) => ListTile(
                      leading: const Icon(Icons.visibility_off_outlined),
                      title: const Text('Tin không còn công khai'),
                      subtitle: const Text(
                        'Tin đã ẩn, đã trao đổi hoặc đã xóa.',
                      ),
                      trailing: IconButton(
                        tooltip: 'Bỏ lưu',
                        onPressed: () =>
                            toggleListingSaved(context, store, missing[i]),
                        icon: const Icon(Icons.heart_broken_outlined),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EmptySaved extends StatelessWidget {
  const _EmptySaved({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              color: context.panel(AppColors.blueSoft),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.favorite_border_rounded,
              size: 58,
              color: context.palette.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Chưa có món đồ đã lưu',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            'Nhấn biểu tượng trái tim để lưu lại những món đồ bạn quan tâm.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.onSurfaceVariant),
          ),
          const SizedBox(height: 26),
          SizedBox(
            width: 220,
            child: FilledButton(
              onPressed: onBack,
              child: const Text('Khám phá ngay'),
            ),
          ),
        ],
      ),
    );
  }
}
