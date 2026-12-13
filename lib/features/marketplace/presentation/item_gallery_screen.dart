import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';

import '../../../core/widgets/v2_components.dart';
import '../application/marketplace_store.dart';
import '../domain/marketplace_models.dart';
import 'widgets/listing_cards.dart';

class ItemGalleryScreen extends StatefulWidget {
  const ItemGalleryScreen({
    super.key,
    required this.listing,
    required this.store,
    this.initialIndex = 0,
    required this.onCondition,
  });

  final Listing listing;
  final MarketplaceStore store;
  final int initialIndex;
  final void Function(BuildContext) onCondition;

  @override
  State<ItemGalleryScreen> createState() => _ItemGalleryScreenState();
}

class _ItemGalleryScreenState extends State<ItemGalleryScreen> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _jumpTo(int index) {
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (_, _) => _gallery(context),
    );
  }

  Widget _gallery(BuildContext context) {
    final listing = widget.store.listingById(widget.listing.id);
    if (listing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Tin này không còn hiển thị.')),
      );
    }
    final images = listing.imageUrls;
    final tint = listingPhotoTint(widget.listing);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.forest,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'RELOOP / THƯ VIỆN ẢNH',
                        style: const TextStyle(
                          color: AppColors.lime,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng thư viện ảnh',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.cream,
                      ),
                    ),
                    AnimatedBuilder(
                      animation: widget.store,
                      builder: (_, _) => IconButton(
                        onPressed: () => toggleListingSaved(
                          context,
                          widget.store,
                          widget.listing.id,
                        ),
                        icon: Icon(
                          widget.store.isSaved(widget.listing.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: widget.store.isSaved(widget.listing.id)
                              ? AppColors.red
                              : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    listing.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: V2Typography.display.copyWith(
                      color: AppColors.cream,
                      fontSize: 30,
                    ),
                  ),
                ),
              ),
              Text(
                '${images.isEmpty ? 0 : (_index + 1).clamp(1, images.length)} / ${images.length}',
                style: const TextStyle(
                  color: AppColors.lime,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: images.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (_, index) => Center(
                      child: Hero(
                        tag: index == 0
                            ? 'listing-${widget.listing.id}'
                            : 'listing-${widget.listing.id}-$index',
                        child: ProductPhoto(
                          imageUrl: images[index],
                          width: double.infinity,
                          fit: BoxFit.contain,
                          backgroundColor: AppColors.forest,
                          borderRadius: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, index) => GestureDetector(
                    onTap: () => _jumpTo(index),
                    child: Container(
                      padding: EdgeInsets.all(index == _index ? 2 : 0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: index == _index
                            ? Border.all(color: AppColors.lime, width: 2)
                            : null,
                      ),
                      child: ProductPhoto(
                        imageUrl: Listing.thumbnailFor(images[index]),
                        width: 62,
                        height: 62,
                        borderRadius: 10,
                        backgroundColor: tint,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: V2ActionBar(
          child: Row(
            children: [
              Expanded(
                child: V2Button(
                  label: 'Đóng',
                  color: AppColors.cream,
                  icon: Icons.close,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: V2Button(
                  label: 'Tình trạng',
                  icon: Icons.fact_check_outlined,
                  onPressed: () => widget.onCondition(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
