import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../../../data/mock_product.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController(text: 'đèn bàn');
  int _selectedFilter = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const products = [
      MockProducts.lampClip,
      MockProducts.readingLamp,
      MockProducts.minimalLamp,
    ];
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
            child: Row(
              children: [
                Text(
                  'Tìm kiếm',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => DemoNotice.show(context),
                  icon: const Icon(
                    Icons.filter_list_rounded,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.blue,
                ),
                suffixIcon: IconButton(
                  onPressed: _controller.clear,
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
              ),
              onSubmitted: (_) => setState(() {}),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 24, 22, 8),
            child: Text(
              'Bộ lọc nhanh',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              children: List.generate(3, (index) {
                const labels = ['Trong 1 km', 'Dưới 200K', 'Tình trạng tốt'];
                final selected = _selectedFilter == index;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedFilter = index),
                    label: Text(labels[index]),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.muted,
                    ),
                    selectedColor: index == 1
                        ? AppColors.green
                        : AppColors.blue,
                    backgroundColor: Colors.white,
                    side: selected
                        ? BorderSide.none
                        : const BorderSide(color: AppColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(99),
                    ),
                    showCheckmark: false,
                  ),
                );
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
            child: Row(
              children: [
                Text(
                  '18 kết quả',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                const Text(
                  'Gần nhất',
                  style: TextStyle(
                    color: AppColors.blue,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) => _SearchProductCard(
                product: products[index],
                isSaved: index == 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchProductCard extends StatelessWidget {
  const _SearchProductCard({required this.product, required this.isSaved});

  final MockProduct product;
  final bool isSaved;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => DemoNotice.show(
        context,
        'Chi tiết món đồ sẽ được bổ sung ở milestone tiếp theo',
      ),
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
            ProductPhoto(
              imageUrl: product.imageUrl,
              width: 108,
              height: 106,
              borderRadius: 16,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.price,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: product.isFree ? AppColors.green : AppColors.blue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.distance,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isSaved ? AppColors.red : AppColors.muted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
