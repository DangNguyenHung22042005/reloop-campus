import '../../campus/campus_map.dart';
import '../../campus/campus_point.dart';
import '../../../core/theme/appearance.dart';
import '../../../core/widgets/loading_surface.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../messaging/application/messaging_store.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../../marketplace/domain/listing_search.dart';
import '../../marketplace/presentation/item_detail_screen.dart';
import '../../marketplace/presentation/widgets/listing_cards.dart';
import '../../safety/application/report_store.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.store,
    required this.messagingStore,
    required this.reportStore,
    this.mapTiles = true,
  });

  final bool mapTiles;
  final MarketplaceStore store;
  final MessagingStore messagingStore;
  final ReportStore reportStore;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller;
  bool _map = false;
  CampusPoint? _point;
  bool _legacy = false;
  void _select(CampusPoint? point, {bool legacy = false}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _point = point;
      _legacy = legacy;
    });
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.store.query);
    widget.store.addListener(_syncText);
  }

  void _syncText() {
    if (_controller.text != widget.store.query) {
      _point = null;
      _legacy = false;
      _controller.text = widget.store.query;
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_syncText);
    _controller.dispose();
    super.dispose();
  }

  void _submitSearch(String value) =>
      widget.store.setQuery(value, addToHistory: true);

  void _openListing(Listing listing) {
    if (widget.store.query.trim().isNotEmpty) _submitSearch(widget.store.query);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailScreen(
          listing: listing,
          store: widget.store,
          messagingStore: widget.messagingStore,
          reportStore: widget.reportStore,
        ),
      ),
    );
  }

  void _clearSearch() {
    _controller.clear();
    widget.store.clearSearch();
  }

  void _openSort() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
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
                  label: 'Gần khu C',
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
                _SortOption(
                  store: widget.store,
                  value: ListingSort.priceHighToLow,
                  label: 'Giá cao đến thấp',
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
          final results = widget.store.filteredListings;
          final counts = <CampusPoint, int>{};
          var legacy = 0;
          for (final item in results) {
            final p = item.point;
            if (p == null) {
              legacy++;
            } else {
              counts[p] = (counts[p] ?? 0) + 1;
            }
          }
          final selected = counts.containsKey(_point) ? _point : null;
          final showLegacy = _legacy && legacy > 0;
          final products = (!showLegacy && selected == null)
              ? results
              : results.where((item) => item.point == selected).toList();
          return RefreshIndicator(
            onRefresh: widget.store.sync,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                PinnedHeaderSliver(
                  child: ColoredBox(
                    color: context.backdrop,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tìm kiếm',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: _map ? 'Danh sách' : 'Bản đồ',
                            icon: Icon(
                              _map
                                  ? Icons.view_list_rounded
                                  : Icons.map_outlined,
                            ),
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              setState(() => _map = !_map);
                              if (_map) widget.store.requireCatalog();
                            },
                          ),
                          IconButton(
                            tooltip: 'Sắp xếp',
                            onPressed: _openSort,
                            icon: Icon(
                              Icons.filter_list_rounded,
                              color: context.palette.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverList.list(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: context.palette.primary,
                          ),
                          hintText: 'Tìm đồ dùng trong trường',
                          suffixIcon: _controller.text.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: _clearSearch,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 19,
                                  ),
                                ),
                        ),
                        onChanged: widget.store.setQuery,
                        onSubmitted: _submitSearch,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          PopupMenuButton<String>(
                            tooltip: 'Lọc danh mục',
                            onSelected: widget.store.setCategory,
                            itemBuilder: (_) => [
                              for (final c in campusCategories)
                                CheckedPopupMenuItem(
                                  value: c,
                                  checked: c == widget.store.selectedCategory,
                                  child: Text(c),
                                ),
                            ],
                            child: Chip(
                              backgroundColor: context.panel(AppColors.mint),
                              label: Text(
                                widget.store.selectedCategory == 'Tất cả'
                                    ? 'Danh mục'
                                    : widget.store.selectedCategory,
                              ),
                              avatar: const Icon(Icons.expand_more, size: 18),
                            ),
                          ),
                          PopupMenuButton<int>(
                            tooltip: 'Lọc hình thức',
                            onSelected: (i) => widget.store.setMode(
                              i < 0 ? null : ExchangeMode.values[i],
                            ),
                            itemBuilder: (_) => [
                              for (final (i, name) in const [
                                'Tất cả',
                                'Bán',
                                'Tặng',
                                'Đổi',
                                'Cho mượn',
                              ].indexed)
                                CheckedPopupMenuItem(
                                  value: i - 1,
                                  checked:
                                      (widget.store.mode?.index ?? -1) == i - 1,
                                  child: Text(name),
                                ),
                            ],
                            child: Chip(
                              backgroundColor: context.panel(
                                AppColors.lavender,
                              ),
                              label: Text(
                                const [
                                  'Hình thức',
                                  'Bán',
                                  'Tặng',
                                  'Đổi',
                                  'Cho mượn',
                                ][(widget.store.mode?.index ?? -1) + 1],
                              ),
                              avatar: const Icon(Icons.expand_more, size: 18),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _select(null);
                              widget.store.resetSearchAndFilters();
                            },
                            child: const Text('Xóa lọc'),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        children: [
                          _FilterChip(
                            label: '1 km từ khu C',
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
                    if (!_map && (showLegacy || selected != null))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: InputChip(
                            label: Text(selected?.label ?? 'Chưa có ghim'),
                            onDeleted: () => _select(null),
                          ),
                        ),
                      ),
                    if (_map)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bản đồ VKU',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const Text(
                              'Chạm ghim số để xem tin. Ghim chữ là điểm chưa có tin phù hợp.',
                            ),
                            const SizedBox(height: 8),
                            CampusMap(
                              tiles: widget.mapTiles,
                              points: {
                                for (final p in CampusPoint.values)
                                  p: counts[p] ?? 0,
                              },
                              selected: selected,
                              onSelect: (p) {
                                _select(p);

                                showModalBottomSheet<void>(
                                  context: context,
                                  showDragHandle: true,
                                  useSafeArea: true,
                                  builder: (sheet) => ListenableBuilder(
                                    listenable: widget.store,
                                    builder: (_, _) {
                                      final current = widget
                                          .store
                                          .filteredListings
                                          .where((i) => i.point == p)
                                          .toList();
                                      return ListView(
                                        shrinkWrap: true,
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          0,
                                          16,
                                          24,
                                        ),
                                        children: [
                                          Text(
                                            p.label,
                                            style: Theme.of(sheet)
                                                .textTheme
                                                .titleLarge,
                                          ),
                                          DirectionsButton(p),
                                          if (current.isEmpty)
                                            const Text(
                                              'Không còn tin tại đây.',
                                            ),
                                          for (final listing in current)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 10,
                                              ),
                                              child: ListingListCard(
                                                listing: listing,
                                                store: widget.store,
                                                onTap: () {
                                                  Navigator.pop(sheet);
                                                  _openListing(listing);
                                                },
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                            if (counts.isEmpty && legacy > 0)
                              const Text(
                                'Các tin này chỉ có địa chỉ chữ. Chưa thể đặt ghim trên bản đồ.',
                              ),
                            Wrap(
                              spacing: 6,
                              children: [
                                ChoiceChip(
                                  label: Text('Tất cả (${results.length})'),
                                  selected: selected == null && !showLegacy,
                                  onSelected: (_) => _select(null),
                                ),
                                for (final entry in counts.entries)
                                  ChoiceChip(
                                    label: Text(
                                      '${entry.key.label} (${entry.value})',
                                    ),
                                    selected: selected == entry.key,
                                    onSelected: (_) => _select(entry.key),
                                  ),
                                if (legacy > 0)
                                  ChoiceChip(
                                    label: Text('Chưa có ghim ($legacy)'),
                                    selected: showLegacy,
                                    onSelected: (_) =>
                                        _select(null, legacy: true),
                                  ),
                              ],
                            ),
                            if (selected != null) DirectionsButton(selected),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${products.length}${widget.store.more ? "+" : ""} kết quả',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          Text(
                            _sortLabel(widget.store.sort),
                            style: TextStyle(
                              color: context.palette.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (widget.store.feedFailed || widget.store.syncFailed)
                  SliverToBoxAdapter(
                    child: TextButton(
                      onPressed: widget.store.sync,
                      child: const Text('Không tải được tin. Thử lại'),
                    ),
                  )
                else if (products.isEmpty && !widget.store.busy)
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
                    itemCount: products.length.clamp(
                      0,
                      widget.store.searchCount,
                    ),
                    itemBuilder: (context, index) {
                      final listing = products[index];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(22, 4, 22, 10),
                        child: ListingListCard(
                          listing: listing,
                          store: widget.store,
                          onTap: () => _openListing(listing),
                        ),
                      );
                    },
                  ),
                if (widget.store.busy)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: LoadingSurface(height: 108),
                    ),
                  )
                else if ((widget.store.more ||
                        products.length > widget.store.searchCount) &&
                    !widget.store.feedFailed)
                  SliverToBoxAdapter(
                    child: TextButton(
                      onPressed: widget.store.nextSearch,
                      child: const Text('Tải thêm kết quả'),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 18)),
              ],
            ),
          );
        },
      ),
    );
  }

  String _sortLabel(ListingSort sort) => switch (sort) {
    ListingSort.relevant => 'Phù hợp nhất',
    ListingSort.nearest => 'Gần khu C',
    ListingSort.newest => 'Mới đăng',
    ListingSort.priceLowToHigh => 'Giá thấp nhất',
    ListingSort.priceHighToLow => 'Giá cao nhất',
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
          color: selected
              ? (context.night ? AppColors.forest : Colors.white)
              : context.palette.onSurfaceVariant,
        ),
        selectedColor: context.night ? AppColors.lime : selectedColor,
        backgroundColor: context.palette.surface,
        side: selected
            ? BorderSide.none
            : BorderSide(color: context.borderTone),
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
              decoration: BoxDecoration(
                color: context.panel(AppColors.blueSoft),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 72,
                color: context.palette.primary,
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
                ?.copyWith(color: context.palette.onSurfaceVariant),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: onClear,
            child: const Text('Xóa từ khóa và bộ lọc'),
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
              color: selected
                  ? context.palette.primary
                  : context.palette.onSurfaceVariant,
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
