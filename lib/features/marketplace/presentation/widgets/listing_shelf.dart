import 'package:flutter/material.dart';

import '../../application/marketplace_store.dart';
import '../../domain/marketplace_models.dart';
import 'listing_cards.dart';

class ListingShelf extends StatelessWidget {
  const ListingShelf({
    super.key,
    required this.title,
    required this.items,
    required this.store,
    required this.onOpen,
    required this.empty,
  });
  final String title, empty;
  final MarketplaceStore store;
  final List<Listing> items;
  final void Function(Listing, String) onOpen;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width * .44).clamp(142.0, 192.0);
    final scaler = MediaQuery.textScalerOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text(empty, style: Theme.of(context).textTheme.bodyMedium)
          else
            SizedBox(
              height:
                  width / 1.75 +
                  scaler.scale(12) * 2.4 +
                  scaler.scale(11) * 1.6 +
                  18,
              child: ListView.separated(
                key: PageStorageKey(title),
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, index) {
                  final item = items[index];
                  final tag = '$title-${item.id}';
                  return SizedBox(
                    width: width,
                    child: ListingGridCard(
                      key: ValueKey(tag),
                      listing: item,
                      store: store,
                      coverTag: tag,
                      onTap: () => onOpen(item, tag),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
