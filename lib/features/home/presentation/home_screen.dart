import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../../../data/mock_product.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSearchTap});

  final VoidCallback onSearchTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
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
                      onPressed: () => DemoNotice.show(context),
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
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _CategoryChip('Tất cả', selected: true),
                    _CategoryChip('Sách'),
                    _CategoryChip('Điện tử'),
                    _CategoryChip('Nội thất'),
                  ],
                ),
                const SizedBox(height: 10),
                SectionHeader(
                  title: 'Gần bạn',
                  action: 'Xem tất cả',
                  onAction: null,
                ),
                const SizedBox(height: 8),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _SmallProductCard(product: MockProducts.lamp),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: _SmallProductCard(product: MockProducts.books),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                const SectionHeader(title: 'Dành cho bạn'),
                const SizedBox(height: 8),
                const _RecommendationCard(product: MockProducts.chair),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip(this.label, {this.selected = false});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? AppColors.blue : Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: selected ? null : Border.all(color: AppColors.line),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.muted,
        ),
      ),
    );
  }
}

class _SmallProductCard extends StatelessWidget {
  const _SmallProductCard({required this.product});

  final MockProduct product;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            AspectRatio(
              aspectRatio: 1.15,
              child: ProductPhoto(imageUrl: product.imageUrl),
            ),
            if (product.badge != null)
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
                    product.badge!,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.blue,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 5),
        Text(
          '${product.price} · ${product.distance}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: product.isFree ? FontWeight.w700 : FontWeight.w400,
            color: product.isFree ? AppColors.green : AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.product});

  final MockProduct product;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          ProductPhoto(
            imageUrl: product.imageUrl,
            width: 96,
            height: 96,
            borderRadius: 16,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 7),
                const Text(
                  'Tình trạng: Tốt',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 7),
                Text(
                  '${product.price} · ${product.distance}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.favorite_border_rounded, color: AppColors.red),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}
