import '../../../core/theme/appearance.dart';
import '../../deals/deal_screens.dart';
import '../../deals/deal_repository.dart';

import 'package:flutter/material.dart';

import '../../../core/widgets/loading_surface.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../../marketplace/presentation/item_detail_screen.dart';
import 'create_listing_screen.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key, required this.store});

  final MarketplaceStore store;

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  ListingStatus? _filter;

  List<Listing> get _visibleListings => widget.store.myListings
      .where((listing) => _filter == null || listing.status == _filter)
      .toList(growable: false);

  void _message(String value) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  void _openCreate() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(body: CreateListingScreen(store: widget.store)),
    ),
  );

  void _openDetails(Listing listing) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ItemDetailScreen(listing: listing, store: widget.store),
    ),
  );

  void _openEdit(Listing listing) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        body: CreateListingScreen(store: widget.store, listingToEdit: listing),
      ),
    ),
  );

  Future<void> _changeStatus(Listing listing, ListingStatus status) async {
    Navigator.of(context).pop();
    if (status != ListingStatus.hidden) {
      final again = status == ListingStatus.active;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(again ? 'Hiển thị lại tin?' : 'Xác nhận đã trao đổi'),
          content: Text(
            again ? 'Mọi người sẽ thấy tin này trên bảng tin.' : 'Tin sẽ được gỡ khỏi bảng tin và chuyển sang mục đã trao đổi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    try {
      if (!await widget.store.changeListingStatus(listing.id, status)) {
        if (mounted) _message('Chưa đổi được trạng thái. Hãy thử lại.');
        return;
      }
    } catch (_) {
      if (mounted) _message('Chưa đổi được trạng thái. Hãy thử lại.');
      return;
    }
    if (!mounted) return;
    final message = switch (status) {
      ListingStatus.active => 'Tin đăng đã hiển thị trở lại.',
      ListingStatus.hidden => 'Tin đăng đã được ẩn khỏi Marketplace.',
      ListingStatus.sold => 'Đã đánh dấu món đồ là đã bán / trao đổi.',
    };
    _message(message);
  }

  Future<void> _confirmDelete(Listing listing) async {
    Navigator.of(context).pop();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.delete_outline_rounded,
          color: context.alertTone,
          size: 34,
        ),
        title: const Text('Xóa tin đăng?'),
        content: Text(
          '“${listing.title}” sẽ bị xóa khỏi danh sách của bạn. Thao tác này không thể hoàn tác.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.error,
              foregroundColor: context.palette.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa tin'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final deleted = await widget.store.deleteListing(listing.id);
      if (mounted) {
        _message(
          deleted ? 'Đã xóa tin đăng.' : 'Chưa xóa được tin. Hãy thử lại.',
        );
      }
    } catch (_) {
      if (mounted) _message('Chưa xóa được tin. Hãy thử lại.');
    }
  }

  void _showActions(Listing listing) {
    if (listing.moderated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Quản trị viên đã ẩn tin này. Hãy liên hệ Hỗ trợ nếu cần xem xét lại.',
          ),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.visibility_outlined),
                title: const Text('Xem chi tiết'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openDetails(listing);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.edit_outlined,
                  color: context.palette.primary,
                ),
                title: const Text('Chỉnh sửa tin đăng'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openEdit(listing);
                },
              ),
              if (listing.status == ListingStatus.active)
                ListTile(
                  leading: const Icon(
                    Icons.visibility_off_outlined,
                    color: AppColors.amber,
                  ),
                  title: const Text('Ẩn tin đăng'),
                  subtitle: const Text('Tin sẽ không còn ở Home và Tìm kiếm'),
                  onTap: () => _changeStatus(listing, ListingStatus.hidden),
                )
              else
                ListTile(
                  leading: Icon(Icons.replay_rounded, color: context.positive),
                  title: const Text('Hiển thị lại tin'),
                  onTap: () => _changeStatus(listing, ListingStatus.active),
                ),
              if (listing.status != ListingStatus.sold)
                ListTile(
                  leading: Icon(
                    Icons.task_alt_rounded,
                    color: context.positive,
                  ),
                  title: const Text('Đánh dấu đã bán / trao đổi'),
                  onTap: () => _changeStatus(listing, ListingStatus.sold),
                ),
              const Divider(),
              ListTile(
                leading: Icon(Icons.delete_outline, color: context.alertTone),
                title: Text(
                  'Xóa tin đăng',
                  style: TextStyle(color: context.alertTone),
                ),
                onTap: () => _confirmDelete(listing),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: widget.store,
        builder: (_, _) {
          final listings = _visibleListings;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Tin đăng của tôi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tạo tin mới',
                      onPressed: _openCreate,
                      icon: Icon(
                        Icons.add_circle_outline_rounded,
                        color: context.palette.primary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 43,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterChip(
                      label: 'Tất cả',
                      count: widget.store.myListings.length,
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    _FilterChip(
                      label: 'Đang hiển thị',
                      count: widget.store.myListings
                          .where((item) => item.status == ListingStatus.active)
                          .length,
                      selected: _filter == ListingStatus.active,
                      onTap: () =>
                          setState(() => _filter = ListingStatus.active),
                    ),
                    _FilterChip(
                      label: 'Đã ẩn',
                      count: widget.store.myListings
                          .where((item) => item.status == ListingStatus.hidden)
                          .length,
                      selected: _filter == ListingStatus.hidden,
                      onTap: () =>
                          setState(() => _filter = ListingStatus.hidden),
                    ),
                    _FilterChip(
                      label: 'Đã bán / trao đổi',
                      count: widget.store.myListings
                          .where((item) => item.status == ListingStatus.sold)
                          .length,
                      selected: _filter == ListingStatus.sold,
                      onTap: () => setState(() => _filter = ListingStatus.sold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (widget.store.syncFailed)
                TextButton.icon(
                  onPressed: widget.store.sync,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Chưa tải được tin. Thử lại'),
                ),
              Expanded(
                child: widget.store.loading && listings.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: LoadingSurface(),
                      )
                    : listings.isEmpty
                    ? _EmptyListings(filtered: _filter != null)
                    : RefreshIndicator(
                        onRefresh: widget.store.sync,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                          itemCount: listings.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 16),
                          itemBuilder: (_, index) {
                            final listing = listings[index];
                            return _MyListingCard(
                              listing: listing,
                              onTap: () => listing.moderated
                                  ? _showActions(listing)
                                  : listing.hold == null
                                  ? _openDetails(listing)
                                  : openDeal(
                                      context,
                                      DealRepository(listing.seller.id),
                                      listing.hold!,
                                    ),
                              onMore: () => listing.hold == null
                                  ? _showActions(listing)
                                  : openDeal(
                                      context,
                                      DealRepository(listing.seller.id),
                                      listing.hold!,
                                    ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      label: Text('$label ($count)'),
      showCheckmark: false,
      selectedColor: context.panel(AppColors.blueSoft),
      side: BorderSide(
        color: selected ? context.palette.primary : context.borderTone,
      ),
      labelStyle: TextStyle(
        color: selected
            ? context.palette.primary
            : context.palette.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _EmptyListings extends StatelessWidget {
  const _EmptyListings({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 54,
            color: context.palette.onSurfaceVariant,
          ),
          const SizedBox(height: 14),
          Text(
            filtered ? 'Chưa có tin ở trạng thái này' : 'Bạn chưa có tin đăng',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Các tin đã đăng sẽ được quản lý tập trung tại đây.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.palette.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

class _MyListingCard extends StatelessWidget {
  const _MyListingCard({
    required this.listing,
    required this.onTap,
    required this.onMore,
  });

  final Listing listing;
  final VoidCallback onTap;
  final VoidCallback onMore;

  Color _statusTone(BuildContext context) => switch (listing.status) {
    ListingStatus.active => context.positive,
    ListingStatus.hidden => AppColors.amber,
    ListingStatus.sold => context.palette.onSurfaceVariant,
  };

  IconData get _statusIcon => switch (listing.status) {
    ListingStatus.active => Icons.visibility_outlined,
    ListingStatus.hidden => Icons.visibility_off_outlined,
    ListingStatus.sold => Icons.task_alt_rounded,
  };

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      constraints: const BoxConstraints(minHeight: 146),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderTone),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: listing.status == ListingStatus.active ? 1 : .62,
            child: ProductPhoto(
              imageUrl: listing.thumbnail,
              width: 118,
              height: 124,
              borderRadius: 16,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        listing.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    InkWell(
                      onTap: onMore,
                      customBorder: const CircleBorder(),
                      child: Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(
                          Icons.more_horiz_rounded,
                          color: context.palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _statusTone(context).withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_statusIcon, size: 13, color: _statusTone(context)),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          listing.hold == null
                              ? listing.statusLabel
                              : 'Đang giữ món',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: _statusTone(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  listing.formattedPrice,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: context.palette.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  listing.moderated
                      ? 'Liên hệ Hỗ trợ'
                      : listing.hold != null
                      ? 'Xem giao dịch'
                      : listing.status == ListingStatus.active
                      ? 'Sẵn sàng nhận đề nghị'
                      : 'Chạm ••• để quản lý tin',
                  style: TextStyle(
                    fontSize: 10,
                    color: context.palette.onSurfaceVariant,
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
