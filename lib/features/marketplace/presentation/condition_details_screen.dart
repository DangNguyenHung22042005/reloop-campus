import '../../../core/theme/appearance.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../application/marketplace_store.dart';
import '../domain/marketplace_models.dart';

class ConditionDetailsScreen extends StatelessWidget {
  const ConditionDetailsScreen({
    super.key,
    required this.listing,
    required this.store,
    required this.onSeller,
    required this.onGallery,
  });

  final Listing listing;
  final MarketplaceStore store;
  final void Function(BuildContext, Listing) onSeller;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final item = store.listingById(listing.id);
        if (item == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Tin này không còn hiển thị.')),
          );
        }
        return _body(context, item);
      },
    );
  }

  Widget _body(BuildContext context, Listing listing) {
    final detail = listing.conditionDetail;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                ),
                Expanded(
                  child: Text(
                    'Tình trạng món đồ',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  ProductPhoto(
                    imageUrl: listing.imageUrls.first,
                    width: 100,
                    height: 90,
                    borderRadius: 16,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: context.panel(AppColors.greenSoft),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            listing.conditionLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: context.positive,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Đăng ngày ${listing.createdAt.day}/${listing.createdAt.month}/${listing.createdAt.year}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Đánh giá tổng quan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.panel(AppColors.greenSoft),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${listing.conditionLabel} · ${detail.score}/5',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: context.positive,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          listing.description,
                          style: TextStyle(
                            fontSize: 11,
                            color: context.palette.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Text(
              'Chi tiết kiểm tra',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            _ConditionRow(title: 'Chức năng', value: detail.functionality),
            _ConditionRow(title: 'Ngoại hình', value: detail.appearance),
            _ConditionRow(title: 'Phụ kiện', value: detail.accessories),
            _ConditionRow(
              title: 'Vệ sinh',
              value: detail.cleanliness,
              showDivider: false,
            ),
            const SizedBox(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: Text(listing.seller.displayName),
              subtitle: const Text('Hồ sơ và tin của người bán'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onSeller(context, listing),
            ),
            InkWell(
              onTap: onGallery,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.panel(AppColors.amberSoft),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.photo_camera_outlined, color: AppColors.amber),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mở thư viện ảnh',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Xem ảnh lớn để kiểm tra tình trạng',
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
            ),
          ],
        ),
      ),
    );
  }
}

class _ConditionRow extends StatelessWidget {
  const _ConditionRow({
    required this.title,
    required this.value,
    this.showDivider = true,
  });

  final String title;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: context.panel(AppColors.greenSoft),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 15, color: context.positive),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(bottom: 12),
              decoration: showDivider
                  ? BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: context.borderTone),
                      ),
                    )
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 11,
                      color: context.palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
