import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/product_photo.dart';
import '../../application/marketplace_store.dart';
import '../../domain/marketplace_models.dart';

class ListingGridCard extends StatelessWidget {
  const ListingGridCard({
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 1.15,
                child: Hero(
                  tag: 'listing-${listing.id}',
                  child: ProductPhoto(
                    imageUrl: listing.imageUrls.first,
                    borderRadius: 18,
                  ),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .94),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    listing.primaryModeLabel,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color:
                          listing.exchangeModes.first == ExchangeMode.giveAway
                          ? AppColors.green
                          : AppColors.blue,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: AnimatedBuilder(
                  animation: store,
                  builder: (_, _) => Material(
                    color: Colors.white.withValues(alpha: .94),
                    shape: const CircleBorder(),
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => store.toggleSaved(listing.id),
                      icon: Icon(
                        store.isSaved(listing.id)
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                        color: store.isSaved(listing.id)
                            ? AppColors.red
                            : AppColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            listing.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 5),
          Text(
            listing.formattedPrice,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: listing.price == null ? AppColors.green : AppColors.blue,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${listing.distanceKm.toStringAsFixed(1)} km · ${listing.location}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 126,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Hero(
              tag: 'listing-${listing.id}',
              child: ProductPhoto(
                imageUrl: listing.imageUrls.first,
                width: 108,
                height: 106,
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
                    listing.formattedPrice,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: listing.price == null
                          ? AppColors.green
                          : AppColors.blue,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${listing.distanceKm.toStringAsFixed(1)} km · ${listing.seller.verified ? 'Đã xác minh' : listing.location}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: store,
              builder: (_, _) => IconButton(
                onPressed: () => store.toggleSaved(listing.id),
                icon: Icon(
                  store.isSaved(listing.id)
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: store.isSaved(listing.id)
                      ? AppColors.red
                      : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
