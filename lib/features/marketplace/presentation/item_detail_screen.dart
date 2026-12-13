import '../../account/presentation/account_screens.dart';
import '../../account/application/account_store.dart';
import '../../deals/deal_screens.dart';
import '../../deals/deal_repository.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/ui_helpers.dart';
import '../../../core/widgets/v2_components.dart';
import '../../messaging/application/messaging_store.dart';
import '../../messaging/presentation/conversation_screen.dart';
import '../../safety/application/report_store.dart';
import '../../safety/domain/report_models.dart';
import '../../safety/presentation/report_screen.dart';
import '../application/marketplace_store.dart';
import '../domain/marketplace_models.dart';
import 'condition_details_screen.dart';
import 'item_gallery_screen.dart';
import 'seller_profile_screen.dart';
import 'widgets/listing_cards.dart';

class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({
    super.key,
    required this.listing,
    required this.store,
    this.messagingStore,
    this.reportStore,
  });

  final Listing listing;
  final MarketplaceStore store;
  final MessagingStore? messagingStore;
  final ReportStore? reportStore;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  final _pageController = PageController();
  int _imageIndex = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.store.requireCatalog();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Listing? get _live => widget.store.listingById(widget.listing.id);
  void _condition(BuildContext page) {
    final listing = _live;
    if (listing == null) return;
    openAccountPage(
      page,
      ConditionDetailsScreen(
        listing: listing,
        store: widget.store,
        onSeller: (ctx, item) => openAccountPage(
          ctx,
          SellerProfileScreen(
            seller: item.seller,
            store: widget.store,
            messagingStore: widget.messagingStore,
            reportStore: widget.reportStore,
          ),
        ),
        onGallery: _openGallery,
      ),
    );
  }

  void _openGallery() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemGalleryScreen(
          onCondition: _condition,
          listing: _live ?? widget.listing,
          store: widget.store,
          initialIndex: _imageIndex.clamp(
            0,
            (_live ?? widget.listing).imageUrls.length - 1,
          ),
        ),
      ),
    );
  }

  void _openMoreSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.share_outlined,
                  color: AppColors.blue,
                ),
                title: const Text('Chia sẻ tin đăng'),
                onTap: () {
                  Navigator.pop(context);
                  DemoNotice.show(this.context, 'Đã sao chép liên kết demo');
                },
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: AppColors.red),
                title: const Text('Báo cáo tin đăng'),
                onTap: () {
                  Navigator.pop(context);
                  final reportStore = widget.reportStore;
                  if (reportStore == null) {
                    DemoNotice.show(this.context);
                    return;
                  }
                  Navigator.of(this.context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReportScreen(
                        store: reportStore,
                        targetType: ReportTargetType.listing,
                        targetId: widget.listing.id,
                        targetLabel: widget.listing.title,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openConversation() {
    final messagingStore = widget.messagingStore;
    final reportStore = widget.reportStore;
    if (messagingStore == null || reportStore == null) {
      DemoNotice.show(context);
      return;
    }
    final conversation = messagingStore.openOrCreateForListing(
      _live ?? widget.listing,
    );
    if (conversation == null) {
      DemoNotice.show(
        context,
        'Bạn không thể nhắn tin cho tin đăng của chính mình.',
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationScreen(
          conversationId: conversation.id,
          messagingStore: messagingStore,
          marketplaceStore: widget.store,
          reportStore: reportStore,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (_, _) => _details(context),
  );
  Widget _details(BuildContext context) {
    final listing = _live;
    if (listing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: widget.store.busy
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.store.feedFailed)
                      TextButton(
                        onPressed: widget.store.sync,
                        child: const Text('Thử tải lại tin'),
                      )
                    else ...[
                      const Text('Tin đã ẩn, đã trao đổi hoặc đã xóa.'),
                      if (widget.store.isSaved(widget.listing.id))
                        TextButton(
                          onPressed: () => toggleListingSaved(
                            context,
                            widget.store,
                            widget.listing.id,
                          ),
                          child: const Text('Bỏ lưu'),
                        ),
                    ],
                  ],
                ),
        ),
      );
    }
    final profile = listing.seller.id == widget.store.currentSeller.id
        ? AccountStore.instance.publicProfile
        : null;
    final sellerName = profile?.displayName ?? listing.seller.displayName;
    final images = listing.imageUrls;
    final tint = listingPhotoTint(listing);
    final canSchedule =
        listing.seller.id != widget.store.currentSeller.id &&
        listing.status == ListingStatus.active;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('CHI TIẾT MÓN ĐỒ', style: V2Typography.eyebrow),
        actions: [
          AnimatedBuilder(
            animation: widget.store,
            builder: (_, _) => IconButton(
              tooltip: 'Lưu món đồ',
              onPressed: () =>
                  toggleListingSaved(context, widget.store, listing.id),
              icon: Icon(
                widget.store.isSaved(listing.id)
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: widget.store.isSaved(listing.id)
                    ? AppColors.red
                    : AppColors.forest,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tuỳ chọn tin',
            onPressed: _openMoreSheet,
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        children: [
          if (!listing.published || listing.status != ListingStatus.active)
            Text(
              listing.status == ListingStatus.active
                  ? 'Tin riêng tư · Lưu lại để công khai'
                  : listing.statusLabel,
            ),
          AspectRatio(
            aspectRatio: 1.21,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (images.isEmpty)
                    ProductPhoto(imageUrl: '', backgroundColor: tint)
                  else
                    PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (index) =>
                          setState(() => _imageIndex = index),
                      itemBuilder: (_, index) => GestureDetector(
                        onTap: _openGallery,
                        child: Hero(
                          tag: index == 0
                              ? 'listing-${listing.id}'
                              : 'listing-${listing.id}-$index',
                          child: ProductPhoto(
                            imageUrl: images[index],
                            backgroundColor: tint,
                            borderRadius: 0,
                          ),
                        ),
                      ),
                    ),
                  if (listing.id == 'lamp-led' && _imageIndex == 0)
                    const Positioned(
                      top: 20,
                      right: 20,
                      child: IgnorePointer(child: V2ReuseSeal()),
                    ),
                  if (images.isNotEmpty)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: ActionChip(
                        avatar: const Icon(
                          Icons.photo_library_outlined,
                          size: 16,
                        ),
                        label: Text(
                          '${(_imageIndex + 1).clamp(1, images.length).toString().padLeft(2, '0')} / ${images.length.toString().padLeft(2, '0')}',
                        ),
                        tooltip: 'Xem thư viện ảnh',
                        onPressed: _openGallery,
                        backgroundColor: AppColors.cream,
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              V2Pill(label: listing.primaryModeLabel, color: AppColors.lime),
              ActionChip(
                onPressed: () => _condition(context),
                avatar: const Icon(Icons.chevron_right_rounded, size: 16),
                label: Text(listing.conditionLabel),
                backgroundColor: AppColors.lavender,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            listing.title,
            style: V2Typography.display.copyWith(fontSize: 34),
          ),
          const SizedBox(height: 5),
          Text(
            listing.formattedPrice,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 10),
          if (listing.swapFor.isNotEmpty)
            Text('Món muốn đổi · ${listing.swapFor}'),
          if (listing.loanPeriod.isNotEmpty)
            Text(
              'Thời hạn · ${listing.loanPeriod}\nĐiều kiện trả · ${listing.returnTerms}',
            ),
          if (listing.availability.isNotEmpty)
            Text('Giờ gặp · ${listing.availability.join(", ")}'),
          Text(
            listing.description,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            color: AppColors.lavender,
            child: ListTile(
              leading: V2Avatar(
                label: sellerName,
                imageUrl:
                    profile?.avatarUrl ??
                    (listing.seller.id == 'seller-maya'
                        ? 'assets/v2/maya.webp'
                        : listing.seller.avatarUrl),
                size: 46,
              ),
              title: Text(
                sellerName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              subtitle: Text(
                listing.seller.verified
                    ? 'Người bán · Sinh viên đã xác minh'
                    : 'Người bán',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => openAccountPage(
                context,
                SellerProfileScreen(
                  seller: listing.seller,
                  store: widget.store,
                  messagingStore: widget.messagingStore,
                  reportStore: widget.reportStore,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            color: AppColors.mint,
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: Text(
                'Điểm hẹn: ${listing.location}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: V2ActionBar(
        child: Row(
          children: [
            Expanded(
              child: V2Button(
                label: 'Nhắn tin',
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: _openConversation,
              ),
            ),
            if (canSchedule) ...[
              const SizedBox(width: 10),
              Expanded(
                child: V2Button(
                  label: 'Đề nghị',
                  icon: Icons.calendar_today_outlined,
                  color: AppColors.cream,
                  onPressed: () => openAccountPage(
                    context,
                    ProposalForm(
                      repo: DealRepository(widget.store.currentSeller.id),
                      item: listing,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
