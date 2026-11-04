import '../../account/presentation/account_screens.dart';
import '../../account/presentation/appointment_screens.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/ui_helpers.dart';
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
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openGallery() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemGalleryScreen(
          listing: widget.listing,
          store: widget.store,
          initialIndex: _imageIndex,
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
    final conversation = messagingStore.openOrCreateForListing(widget.listing);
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
  Widget build(BuildContext context) {
    final listing = widget.listing;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
                  ),
                  Text(
                    'Chi tiết món đồ',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _openMoreSheet,
                    icon: const Icon(Icons.more_horiz_rounded),
                  ),
                  AnimatedBuilder(
                    animation: widget.store,
                    builder: (_, _) => IconButton(
                      onPressed: () => widget.store.toggleSaved(listing.id),
                      icon: Icon(
                        widget.store.isSaved(listing.id)
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: widget.store.isSaved(listing.id)
                            ? AppColors.red
                            : AppColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: _openGallery,
                      child: SizedBox(
                        height: 292,
                        child: Stack(
                          children: [
                            PageView.builder(
                              controller: _pageController,
                              itemCount: listing.imageUrls.length,
                              onPageChanged: (index) =>
                                  setState(() => _imageIndex = index),
                              itemBuilder: (_, index) => Hero(
                                tag: index == 0
                                    ? 'listing-${listing.id}'
                                    : 'listing-${listing.id}-$index',
                                child: ProductPhoto(
                                  imageUrl: listing.imageUrls[index],
                                  width: double.infinity,
                                  height: 292,
                                  borderRadius: 0,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 14,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  listing.imageUrls.length,
                                  (index) => Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: index == _imageIndex
                                          ? AppColors.blue
                                          : Colors.white.withValues(alpha: .85),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 110),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  listing.title,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineMedium,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.blueSoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  listing.primaryModeLabel,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.blue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            listing.formattedPrice,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.green,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (listing.seller.id !=
                                  widget.store.currentSeller.id &&
                              listing.status == ListingStatus.active) ...[
                            FilledButton.icon(
                              onPressed: () => openAccountPage(
                                context,
                                CheckoutScreen(listing: listing),
                              ),
                              icon: const Icon(Icons.event_available_outlined),
                              label: const Text('Đặt lịch giao dịch'),
                            ),
                            const SizedBox(height: 16),
                          ],
                          InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ConditionDetailsScreen(listing: listing),
                              ),
                            ),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.greenSoft,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    listing.conditionLabel,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.green,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: AppColors.green,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'Mô tả',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 9),
                          Text(
                            listing.description,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.muted),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  color: AppColors.blue,
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        listing.location,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                      Text(
                                        '${listing.distanceKm.toStringAsFixed(1)} km · Điểm gặp trong trường',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Divider(),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SellerProfileScreen(
                                  seller: listing.seller,
                                  store: widget.store,
                                  messagingStore: widget.messagingStore,
                                  reportStore: widget.reportStore,
                                ),
                              ),
                            ),
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 25,
                                    backgroundColor: AppColors.blueSoft,
                                    child: Text(
                                      listing.seller.initials,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.blue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          listing.seller.displayName,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '⭐ ${listing.seller.rating.toStringAsFixed(1)} · ${listing.seller.transactionCount} giao dịch',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (listing.seller.verified)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.greenSoft,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: const Text(
                                        'Sinh viên đã xác minh',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.green,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _openConversation,
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('Nhắn tin cho người bán'),
                ),
              ),
              const SizedBox(width: 12),
              AnimatedBuilder(
                animation: widget.store,
                builder: (_, _) => SizedBox(
                  width: 64,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => widget.store.toggleSaved(listing.id),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Icon(
                      widget.store.isSaved(listing.id)
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: widget.store.isSaved(listing.id)
                          ? AppColors.red
                          : AppColors.red,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
