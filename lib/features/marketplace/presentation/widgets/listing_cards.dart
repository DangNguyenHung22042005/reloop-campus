import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/product_photo.dart';
import '../../../../core/widgets/ui_helpers.dart';
import '../../application/marketplace_store.dart';
import '../../data/cover_palette.dart';
import '../../domain/marketplace_models.dart';

class ListingGridCard extends StatelessWidget {
  const ListingGridCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.store,
  });

  final Listing listing;
  final VoidCallback onTap;
  final MarketplaceStore? store;

  @override
  Widget build(BuildContext context) {
    return _adaptiveCard(listing, _buildCard);
  }

  Widget _buildCard(Color color) {
    final subtitle = switch (listing.exchangeModes.firstOrNull) {
      ExchangeMode.giveAway => 'Tặng',
      ExchangeMode.swap => 'Đổi',
      ExchangeMode.borrow => 'Mượn',
      _ => listing.formattedPrice,
    };
    final marketplace = store;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: marketplace == null ? 2.05 : 1.75,
                  child: Hero(
                    tag: 'listing-${listing.id}',
                    child: ProductPhoto(
                      imageUrl: listing.thumbnail,
                      borderRadius: 0,
                      backgroundColor: color,
                    ),
                  ),
                ),
                if (marketplace != null)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: AnimatedBuilder(
                      animation: marketplace,
                      builder: (context, _) => IconButton.filled(
                        tooltip: 'Lưu món đồ',
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.paper,
                          foregroundColor: marketplace.isSaved(listing.id)
                              ? AppColors.red
                              : AppColors.forest,
                        ),
                        onPressed: () => toggleListingSaved(
                          context,
                          marketplace,
                          listing.id,
                        ),
                        icon: Icon(
                          marketplace.isSaved(listing.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 4, 9, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color listingPhotoTint(Listing listing) =>
    (CoverTone.parse(listing.cardColor) ??
            CoverPalette.cached(listing.imageUrls.firstOrNull ?? "") ??
            CoverTone.fallback(listing.category))
        .color;

Widget _adaptiveCard(Listing listing, Widget Function(Color) build) {
  final cover = listing.imageUrls.firstOrNull;
  final fallback = listingPhotoTint(listing);
  if (listing.cardColor != null || cover == null) return build(fallback);
  final cached = CoverPalette.cached(cover);
  if (cached != null) return build(cached.color);
  return FutureBuilder<CoverTone?>(
    key: ValueKey(cover),
    future: CoverPalette.detect(cover),
    builder: (_, snapshot) => build(snapshot.data?.color ?? fallback),
  );
}

class ListingListCard extends StatelessWidget {
  const ListingListCard({
    super.key,
    required this.listing,
    required this.store,
    required this.onTap,
  });

  final Listing listing;
  final MarketplaceStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _adaptiveCard(listing, (color) => _buildCard(context, color));
  }

  Widget _buildCard(BuildContext context, Color color) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Hero(
              tag: 'listing-${listing.id}',
              child: ProductPhoto(
                imageUrl: listing.thumbnail,
                width: 96,
                height: 96,
                backgroundColor: color,
                borderRadius: 16,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    listing.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    listing.price == null &&
                            listing.exchangeModes.first != ExchangeMode.giveAway
                        ? listing.primaryModeLabel
                        : listing.formattedPrice,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${listing.distanceKm.toStringAsFixed(1)} km · ${listing.seller.verified ? 'Đã xác minh' : listing.location}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.forest),
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: store,
              builder: (_, _) => IconButton(
                onPressed: () => toggleListingSaved(context, store, listing.id),
                icon: Icon(
                  store.isSaved(listing.id)
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: store.isSaved(listing.id)
                      ? AppColors.red
                      : AppColors.forest,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> toggleListingSaved(
  BuildContext context,
  MarketplaceStore store,
  String id,
) async {
  if (!await store.toggleSaved(id) && context.mounted) {
    DemoNotice.show(context, 'Chưa cập nhật được đồ đã lưu. Hãy thử lại.');
  }
}
