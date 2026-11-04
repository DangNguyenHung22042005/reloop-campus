import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../messaging/application/messaging_store.dart';
import '../../safety/application/report_store.dart';
import '../application/marketplace_store.dart';
import 'item_detail_screen.dart';
import 'widgets/listing_cards.dart';

class SavedListingsScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: store,
          builder: (_, _) {
            final listings = store.savedListings;
            return CustomScrollView(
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
                          onPressed: () {},
                          icon: const Icon(Icons.more_horiz_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
                if (listings.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptySaved(onBack: () => Navigator.pop(context)),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(22, 2, 22, 18),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        '${listings.length} món đồ',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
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
                                messagingStore: messagingStore,
                                reportStore: reportStore,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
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
            decoration: const BoxDecoration(
              color: AppColors.blueSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_border_rounded,
              size: 58,
              color: AppColors.blue,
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
                ?.copyWith(color: AppColors.muted),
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
