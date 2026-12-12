import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../messaging/application/messaging_store.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../../marketplace/presentation/item_detail_screen.dart';
import '../../marketplace/presentation/widgets/listing_cards.dart';
import '../../safety/application/report_store.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.store,
    required this.messagingStore,
    required this.reportStore,
  });

  final MarketplaceStore store;
  final MessagingStore messagingStore;
  final ReportStore reportStore;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.store.query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitSearch(String value) =>
      widget.store.setQuery(value, addToHistory: true);

  void _clearSearch() {
    _controller.clear();
    widget.store.clearSearch();
  }

  void _openSort() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => AnimatedBuilder(
        animation: widget.store,
        builder: (_, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sắp xếp theo',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                _SortOption(
                  store: widget.store,
                  value: ListingSort.relevant,
                  label: 'Phù hợp nhất',
                ),
                _SortOption(
                  store: widget.store,
                  value: ListingSort.nearest,
                  label: 'Gần nhất',
                ),
                _SortOption(
                  store: widget.store,
                  value: ListingSort.newest,
                  label: 'Mới đăng',
                ),
                _SortOption(
                  store: widget.store,
                  value: ListingSort.priceLowToHigh,
                  label: 'Giá thấp đến cao',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: widget.store,
        builder: (_, _) {
          final products = widget.store.filteredListings;
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverList.list(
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
                          onPressed: _openSort,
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
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.blue,
                        ),
                        hintText: 'Tìm đồ dùng trong trường',
                        suffixIcon: _controller.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: _clearSearch,
                                icon: const Icon(Icons.close_rounded, size: 19),
                              ),
                      ),
                      onChanged: widget.store.setQuery,
                      onSubmitted: _submitSearch,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(22, 22, 22, 8),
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
                      children: [
                        _FilterChip(
                          label: 'Trong 1 km',
                          selected: widget.store.withinOneKm,
                          onTap: widget.store.toggleWithinOneKm,
                          selectedColor: AppColors.blue,
                        ),
                        _FilterChip(
                          label: 'Dưới 200K',
                          selected: widget.store.underTwoHundredThousand,
                          onTap: widget.store.toggleUnderTwoHundredThousand,
                          selectedColor: AppColors.green,
                        ),
                        _FilterChip(
                          label: 'Tình trạng tốt',
                          selected: widget.store.goodCondition,
                          onTap: widget.store.toggleGoodCondition,
                          selectedColor: AppColors.blue,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${products.length} kết quả',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        Text(
                          _sortLabel(widget.store.sort),
                          style: const TextStyle(
                            color: AppColors.blue,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.store.selectedCategory != 'Tất cả')
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InputChip(
                          label: Text(widget.store.selectedCategory),
                          tooltip: 'Bỏ lọc danh mục',
                          onDeleted: () => widget.store.setCategory('Tất cả'),
                        ),
                      ),
                    ),
                ],
              ),
              if (products.isEmpty)
                SliverToBoxAdapter(
                  child: _NoResults(
                    query: widget.store.query,
                    onClear: () {
                      _controller.clear();
                      widget.store.setCategory('Tất cả');
                      widget.store.resetSearchAndFilters();
                    },
                  ),
                )
              else
                SliverList.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final listing = products[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 10),
                      child: ListingListCard(
                        listing: listing,
                        store: widget.store,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ItemDetailScreen(
                              listing: listing,
                              store: widget.store,
                              messagingStore: widget.messagingStore,
                              reportStore: widget.reportStore,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 18)),
            ],
          );
        },
      ),
    );
  }

  String _sortLabel(ListingSort sort) => switch (sort) {
    ListingSort.relevant => 'Phù hợp nhất',
    ListingSort.nearest => 'Gần nhất',
    ListingSort.newest => 'Mới đăng',
    ListingSort.priceLowToHigh => 'Giá thấp nhất',
  };
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.selectedColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => onTap(),
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.muted,
        ),
        selectedColor: selectedColor,
        backgroundColor: Colors.white,
        side: selected
            ? BorderSide.none
            : const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        showCheckmark: false,
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query, required this.onClear});

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 14),
          Center(
            child: Container(
              width: 150,
              height: 150,
              decoration: const BoxDecoration(
                color: AppColors.blueSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 72,
                color: AppColors.blue,
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text(
            'Chưa tìm thấy món đồ',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            query.isEmpty
                ? 'Thử bỏ bớt một số bộ lọc để xem thêm kết quả.'
                : 'Không có kết quả cho “$query”. Thử dùng từ khóa ngắn hơn hoặc bỏ bớt bộ lọc.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: onClear,
            child: const Text('Xóa từ khóa tìm kiếm'),
          ),
          const SizedBox(height: 24),
          Text(
            'Có thể bạn quan tâm',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            children: [
              Chip(label: Text('Đèn bàn')),
              Chip(label: Text('Máy tính')),
              Chip(label: Text('Giáo trình')),
            ],
          ),
        ],
      ),
    );
  }
}

class _SortOption extends StatelessWidget {
  const _SortOption({
    required this.store,
    required this.value,
    required this.label,
  });

  final MarketplaceStore store;
  final ListingSort value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final selected = store.sort == value;
    return InkWell(
      onTap: () {
        store.setSort(value);
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.blue : AppColors.muted,
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
