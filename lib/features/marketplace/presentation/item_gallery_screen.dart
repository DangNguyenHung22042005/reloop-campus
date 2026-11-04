import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../application/marketplace_store.dart';
import '../domain/marketplace_models.dart';

class ItemGalleryScreen extends StatefulWidget {
  const ItemGalleryScreen({
    super.key,
    required this.listing,
    required this.store,
    this.initialIndex = 0,
  });

  final Listing listing;
  final MarketplaceStore store;
  final int initialIndex;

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
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  }

  @override
  void dispose() {
    _controller.dispose();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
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
    final images = widget.listing.imageUrls;
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      '${_index + 1} / ${images.length}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        DemoNotice.show(context, 'Đã sao chép liên kết demo'),
                    icon: const Icon(Icons.share_outlined, color: Colors.white),
                  ),
                  AnimatedBuilder(
                    animation: widget.store,
                    builder: (_, _) => IconButton(
                      onPressed: () =>
                          widget.store.toggleSaved(widget.listing.id),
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
            Expanded(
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
                      height: double.infinity,
                      borderRadius: 0,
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
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                    ),
                    child: ProductPhoto(
                      imageUrl: images[index],
                      width: 62,
                      height: 62,
                      borderRadius: 10,
                    ),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 22),
              child: Text(
                'Vuốt để xem thêm ảnh',
                style: TextStyle(fontSize: 11, color: Color(0xFFCBD5E1)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
