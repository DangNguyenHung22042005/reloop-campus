import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/photo_uploader.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../../marketplace/presentation/item_detail_screen.dart';
import '../application/create_listing_draft.dart';
import 'my_listings_screen.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({
    super.key,
    required this.store,
    this.listingToEdit,
  });

  final MarketplaceStore store;
  final Listing? listingToEdit;

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  static const _demoImage = 'assets/v2/lamp.webp';

  final _draft = CreateListingDraft();
  final _picker = ImagePicker();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  int _step = 0;
  Listing? _publishedListing;
  bool _saving = false;
  String? _draftListingId;

  bool get _isEditing => widget.listingToEdit != null;

  @override
  void initState() {
    super.initState();
    final listing = widget.listingToEdit;
    if (listing == null) return;
    _draft.loadFrom(listing);
    _titleController.text = listing.title;
    _priceController.text = listing.price?.toString() ?? '';
    _descriptionController.text = listing.description;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _message(String value) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_step > 0) {
      setState(() => _step--);
    } else if (_isEditing) {
      Navigator.of(context).pop();
    }
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step == 2 && _draft.imagePaths.isEmpty) {
      _message('Bro hãy thêm ít nhất một ảnh cho món đồ nhé.');
      return;
    }
    if (_step == 3) {
      final priceText = _priceController.text.replaceAll(RegExp(r'[^0-9]'), '');
      if (_titleController.text.trim().length < 5) {
        _message('Tiêu đề cần có ít nhất 5 ký tự.');
        return;
      }
      if (_descriptionController.text.trim().length < 12) {
        _message('Mô tả thêm một chút để người mua hiểu món đồ nhé.');
        return;
      }
      if (_draft.needsPrice && priceText.isEmpty) {
        _message('Hãy nhập giá bán cho món đồ.');
        return;
      }
      _draft
        ..title = _titleController.text.trim()
        ..description = _descriptionController.text.trim()
        ..price = _draft.needsPrice ? int.tryParse(priceText) : null;
    }
    if (_step == 6 && _draft.availability.isEmpty) {
      _message('Hãy chọn ít nhất một khung giờ có thể gặp.');
      return;
    }
    setState(() => _step++);
  }

  Future<void> _pickFromGallery() async {
    Navigator.of(context).pop();
    final remaining = 5 - _draft.imagePaths.length;
    if (remaining <= 0) return;
    final images = await _picker.pickMultiImage(
      maxWidth: 2160,
      maxHeight: 2160,
      limit: remaining,
    );
    if (!mounted || images.isEmpty) return;
    setState(() => _draft.imagePaths.addAll(images.map((file) => file.path)));
  }

  Future<void> _takePhoto() async {
    Navigator.of(context).pop();
    final image = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 2160,
      maxHeight: 2160,
    );
    if (!mounted || image == null) return;
    setState(() => _draft.imagePaths.add(image.path));
  }

  void _addDemoPhoto() {
    Navigator.of(context).pop();
    setState(() => _draft.imagePaths.add(_demoImage));
  }

  void _showImageSource() {
    if (_draft.imagePaths.length >= 5) {
      _message('Tin đăng đã có tối đa 5 ảnh.');
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Chọn từ thư viện'),
                subtitle: const Text('Có thể chọn nhiều ảnh cùng lúc'),
                onTap: _pickFromGallery,
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Chụp ảnh mới'),
                onTap: _takePhoto,
              ),
              ListTile(
                leading: const Icon(Icons.science_outlined),
                title: const Text('Dùng ảnh sản phẩm demo'),
                subtitle: const Text('Tiện để kiểm tra nhanh luồng UI'),
                onTap: _addDemoPhoto,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Listing _buildListing() {
    final conditionDetail = ListingConditionDetail(
      functionality: _draft.condition == ItemCondition.used
          ? 'Hoạt động ổn định'
          : 'Hoạt động bình thường',
      appearance: _draft.conditionLabel,
      accessories: 'Theo mô tả của người đăng',
      cleanliness: 'Đã vệ sinh trước khi đăng',
      score: _draft.condition == ItemCondition.newItem ? 5 : 4,
    );
    final existing = widget.listingToEdit;
    if (existing != null) {
      return existing.copyWith(
        title: _draft.title,
        description: _draft.description,
        imageUrls: List.unmodifiable(_draft.imagePaths),
        price: _draft.price,
        clearPrice: !_draft.needsPrice,
        category: _draft.category,
        condition: _draft.condition,
        conditionLabel: _draft.conditionLabel,
        exchangeModes: [_draft.mode],
        distanceKm: _draft.location == 'Thư viện trung tâm' ? .4 : .2,
        location: _draft.location,
        conditionDetail: conditionDetail,
      );
    }
    return Listing(
      id: _draftListingId ??= 'user-${DateTime.now().microsecondsSinceEpoch}',
      title: _draft.title,
      description: _draft.description,
      imageUrls: List.unmodifiable(_draft.imagePaths),
      price: _draft.price,
      category: _draft.category,
      condition: _draft.condition,
      conditionLabel: _draft.conditionLabel,
      exchangeModes: [_draft.mode],
      distanceKm: _draft.location == 'Thư viện trung tâm' ? .4 : .2,
      location: _draft.location,
      seller: widget.store.currentSeller,
      createdAt: DateTime.now(),
      featured: true,
      conditionDetail: conditionDetail,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final listing = _buildListing();
    try {
      final saved = _isEditing
          ? await widget.store.updateListing(listing)
                ? widget.store.listingById(listing.id)
                : null
          : await widget.store.publishListing(listing);
      if (!mounted) return;
      if (saved == null) {
        _message('Chưa lưu được tin. Hãy đợi đồng bộ và thử lại.');
        return;
      }
      setState(() => _publishedListing = saved);
    } on PhotoUploadException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) {
        _message('Chưa lưu được tin hoặc ảnh. Kiểm tra kết nối và thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _startAgain() {
    _draftListingId = null;
    _draft.reset();
    _titleController.clear();
    _priceController.clear();
    _descriptionController.clear();
    setState(() {
      _step = 0;
      _publishedListing = null;
    });
  }

  void _openMyListings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MyListingsScreen(store: widget.store),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_publishedListing != null) {
      return PublishedListingView(
        listing: _publishedListing!,
        store: widget.store,
        isEditing: _isEditing,
        onManage: _isEditing
            ? () => Navigator.of(context).pop()
            : _openMyListings,
        onCreateAnother: _startAgain,
      );
    }
    if (_step == 7) {
      return _PreviewView(
        draft: _draft,
        isEditing: _isEditing,
        onBack: _back,
        onPublish: _saving ? null : _save,
      );
    }
    final titles = [
      _isEditing ? 'Chỉnh sửa tin' : 'Tạo tin đăng',
      'Danh mục',
      'Thêm hình ảnh',
      'Thông tin món đồ',
      'Tình trạng món đồ',
      'Vị trí nhận đồ',
      'Thời gian giao nhận',
    ];
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _FlowHeader(
            title: titles[_step],
            step: _step + 1,
            onBack: _step == 0 && !_isEditing ? null : _back,
            trailing: _step == 0 && !_isEditing
                ? IconButton(
                    tooltip: 'Tin đăng của tôi',
                    onPressed: _openMyListings,
                    icon: const Icon(Icons.inventory_2_outlined),
                  )
                : null,
          ),
          Expanded(child: _buildStep()),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
            child: FilledButton(
              onPressed: _next,
              child: Text(_step == 6 ? 'Xem trước tin đăng' : 'Tiếp tục'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() => switch (_step) {
    0 => _ModeStep(
      value: _draft.mode,
      onChanged: (value) => setState(() => _draft.mode = value),
    ),
    1 => _CategoryStep(
      value: _draft.category,
      onChanged: (value) => setState(() => _draft.category = value),
    ),
    2 => _PhotosStep(
      paths: _draft.imagePaths,
      onAdd: _showImageSource,
      onRemove: (index) => setState(() => _draft.imagePaths.removeAt(index)),
    ),
    3 => _DetailsStep(
      mode: _draft.mode,
      titleController: _titleController,
      priceController: _priceController,
      descriptionController: _descriptionController,
    ),
    4 => _ConditionStep(
      value: _draft.condition,
      onChanged: (value) => setState(() => _draft.condition = value),
    ),
    5 => _LocationStep(
      value: _draft.location,
      onChanged: (value) => setState(() => _draft.location = value),
    ),
    _ => _AvailabilityStep(
      selected: _draft.availability,
      onToggle: (slot) => setState(() {
        if (!_draft.availability.add(slot)) _draft.availability.remove(slot);
      }),
    ),
  };
}

class _FlowHeader extends StatelessWidget {
  const _FlowHeader({
    required this.title,
    required this.step,
    this.onBack,
    this.trailing,
  });

  final String title;
  final int step;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
    child: Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 40,
              child: onBack == null
                  ? const SizedBox()
                  : IconButton(
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                      ),
                    ),
            ),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            if (trailing != null) trailing! else const SizedBox(width: 40),
            const SizedBox(width: 6),
            Text(
              '$step/7',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.blue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: step / 7,
            minHeight: 6,
            backgroundColor: AppColors.line,
            color: AppColors.blue,
          ),
        ),
      ],
    ),
  );
}

class _ModeStep extends StatelessWidget {
  const _ModeStep({required this.value, required this.onChanged});

  final ExchangeMode value;
  final ValueChanged<ExchangeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        ExchangeMode.sell,
        Icons.sell_outlined,
        'Bán',
        'Đặt giá và nhận đề nghị mua',
        AppColors.blue,
      ),
      (
        ExchangeMode.giveAway,
        Icons.card_giftcard_rounded,
        'Tặng',
        'Chuyển miễn phí cho sinh viên khác',
        AppColors.green,
      ),
      (
        ExchangeMode.swap,
        Icons.swap_horiz_rounded,
        'Đổi',
        'Trao đổi lấy một món đồ phù hợp',
        AppColors.amber,
      ),
      (
        ExchangeMode.borrow,
        Icons.schedule_rounded,
        'Cho mượn',
        'Thiết lập thời hạn và điều kiện hoàn trả',
        AppColors.purple,
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
      children: [
        Text(
          'Bạn muốn làm gì với món đồ?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        const Text(
          'Có thể thay đổi lựa chọn trước khi xuất bản.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 22),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _ChoiceCard(
              selected: value == item.$1,
              icon: item.$2,
              title: item.$3,
              subtitle: item.$4,
              color: item.$5,
              onTap: () => onChanged(item.$1),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.blueSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.blue, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Bán là hình thức phổ biến nhất tại trường bạn.',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selected ? AppColors.blueSoft : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppColors.blue : AppColors.line,
          width: selected ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: .14),
            foregroundColor: color,
            child: Icon(icon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 5),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: selected ? AppColors.blue : AppColors.line,
          ),
        ],
      ),
    ),
  );
}

class _CategoryStep extends StatelessWidget {
  const _CategoryStep({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Sách',
        Icons.menu_book_rounded,
        'Sách & giáo trình',
        'Giáo trình, truyện, tài liệu',
      ),
      (
        'Điện tử',
        Icons.laptop_mac_rounded,
        'Điện tử',
        'Máy tính, tai nghe, phụ kiện',
      ),
      ('Nội thất', Icons.chair_outlined, 'Nội thất', 'Bàn, ghế, đèn, kệ'),
      (
        'Thời trang',
        Icons.checkroom_rounded,
        'Thời trang',
        'Áo quần, giày, túi',
      ),
      (
        'Di chuyển',
        Icons.pedal_bike_rounded,
        'Di chuyển',
        'Xe đạp, mũ bảo hiểm',
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
      children: [
        Text(
          'Món đồ thuộc nhóm nào?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 20),
        const TextField(
          readOnly: true,
          decoration: InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Tìm danh mục',
          ),
        ),
        const SizedBox(height: 18),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ChoiceCard(
              selected: value == item.$1,
              icon: item.$2,
              title: item.$3,
              subtitle: item.$4,
              color: AppColors.blue,
              onTap: () => onChanged(item.$1),
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotosStep extends StatelessWidget {
  const _PhotosStep({
    required this.paths,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> paths;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
    children: [
      Text('Thêm hình ảnh', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 5),
      const Text(
        'Ảnh rõ giúp món đồ được quan tâm hơn',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
      const SizedBox(height: 20),
      if (paths.isEmpty)
        _UploadBox(onTap: onAdd)
      else ...[
        SizedBox(
          height: 250,
          child: Stack(
            children: [
              Positioned.fill(
                child: ProductPhoto(imageUrl: paths.first, borderRadius: 22),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: _RemovePhoto(onTap: () => onRemove(0)),
              ),
              Positioned(
                bottom: 12,
                left: 12,
                child: _PhotoCount(count: paths.length),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: paths.length < 5 ? paths.length + 1 : paths.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              if (index == paths.length) {
                return InkWell(
                  onTap: onAdd,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 82,
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.blue),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_outlined,
                      color: AppColors.blue,
                    ),
                  ),
                );
              }
              return Stack(
                children: [
                  ProductPhoto(
                    imageUrl: paths[index],
                    width: 82,
                    height: 82,
                    borderRadius: 14,
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: _RemovePhoto(
                      onTap: () => onRemove(index),
                      compact: true,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
      const SizedBox(height: 24),
      Text('Mẹo chụp ảnh tốt', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 15),
      const Wrap(
        spacing: 24,
        runSpacing: 16,
        children: [
          _Tip('Ánh sáng tự nhiên'),
          _Tip('Chụp đủ các góc'),
          _Tip('Nền gọn gàng'),
          _Tip('Làm rõ khuyết điểm'),
        ],
      ),
    ],
  );
}

class _UploadBox extends StatelessWidget {
  const _UploadBox({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(22),
    child: Container(
      height: 260,
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.blue, width: 1.5),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: Colors.white,
            child: Icon(
              Icons.photo_camera_outlined,
              size: 38,
              color: AppColors.blue,
            ),
          ),
          SizedBox(height: 15),
          Text(
            'Chụp ảnh hoặc tải lên',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.blue,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tối đa 5 ảnh · PNG hoặc JPG',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}

class _PhotoCount extends StatelessWidget {
  const _PhotoCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.navy.withValues(alpha: .75),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      '$count/5 ảnh',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _RemovePhoto extends StatelessWidget {
  const _RemovePhoto({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(compact ? 4 : 7),
        child: Icon(
          Icons.close_rounded,
          size: compact ? 15 : 19,
          color: AppColors.red,
        ),
      ),
    ),
  );
}

class _Tip extends StatelessWidget {
  const _Tip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 145,
    child: Row(
      children: [
        const CircleAvatar(
          radius: 10,
          backgroundColor: AppColors.greenSoft,
          child: Icon(Icons.check_rounded, size: 14, color: AppColors.green),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _DetailsStep extends StatelessWidget {
  const _DetailsStep({
    required this.mode,
    required this.titleController,
    required this.priceController,
    required this.descriptionController,
  });

  final ExchangeMode mode;
  final TextEditingController titleController;
  final TextEditingController priceController;
  final TextEditingController descriptionController;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
    children: [
      const _FieldLabel('TIÊU ĐỀ'),
      TextField(
        controller: titleController,
        maxLength: 60,
        decoration: const InputDecoration(
          hintText: 'Ví dụ: Đèn bàn học LED',
          counterText: '',
        ),
      ),
      if (mode == ExchangeMode.sell) ...[
        const SizedBox(height: 18),
        const _FieldLabel('GIÁ'),
        TextField(
          controller: priceController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: '100.000',
            suffixText: 'đ',
          ),
        ),
      ],
      const SizedBox(height: 18),
      const _FieldLabel('MÔ TẢ'),
      TextField(
        controller: descriptionController,
        minLines: 5,
        maxLines: 7,
        maxLength: 500,
        decoration: const InputDecoration(
          hintText:
              'Tình trạng sử dụng, phụ kiện đi kèm, khuyết điểm nếu có...',
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.blueSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lightbulb_outline_rounded, color: AppColors.blue),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Mô tả trung thực giúp giao dịch nhanh hơn và tạo uy tín trong cộng đồng.',
                style: TextStyle(fontSize: 11, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.value);

  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      value,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: AppColors.muted,
      ),
    ),
  );
}

class _ConditionStep extends StatelessWidget {
  const _ConditionStep({required this.value, required this.onChanged});

  final ItemCondition value;
  final ValueChanged<ItemCondition> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = [
      (ItemCondition.newItem, 'Mới', 'Chưa qua sử dụng, còn nguyên vẹn'),
      (
        ItemCondition.likeNew,
        'Như mới',
        'Đã dùng rất ít, gần như không có dấu vết',
      ),
      (ItemCondition.good, 'Tốt', 'Hoạt động ổn định, có dấu hiệu sử dụng nhẹ'),
      (
        ItemCondition.used,
        'Đã qua sử dụng',
        'Có dấu vết rõ nhưng vẫn dùng tốt',
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
      children: [
        Text(
          'Món đồ hiện thế nào?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        const Text(
          'Chọn mức gần nhất với tình trạng thực tế.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 22),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _ChoiceCard(
              selected: value == item.$1,
              icon: Icons.verified_outlined,
              title: item.$2,
              subtitle: item.$3,
              color: AppColors.green,
              onTap: () => onChanged(item.$1),
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationStep extends StatelessWidget {
  const _LocationStep({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Thư viện trung tâm', 'Điểm gặp an toàn · 0,4 km'),
      ('Sảnh ký túc xá A', 'Có bảo vệ · 0,2 km'),
      ('Vị trí tùy chỉnh', 'Chỉ hiển thị sau khi chấp nhận'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
      children: [
        Container(
          height: 190,
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: AppColors.blueMid,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(child: CustomPaint(painter: _MapPainter())),
              Container(
                width: 78,
                height: 78,
                decoration: const BoxDecoration(
                  color: AppColors.greenSoft,
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(
                    BorderSide(color: AppColors.green, width: 2),
                  ),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 38,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
        ),
        Text(
          'Chọn điểm giao nhận',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 14),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: _ChoiceCard(
              selected: value == item.$1,
              icon: Icons.location_on_outlined,
              title: item.$1,
              subtitle: item.$2,
              color: AppColors.blue,
              onTap: () => onChanged(item.$1),
            ),
          ),
        ),
        const Row(
          children: [
            Icon(Icons.check_box_rounded, color: AppColors.blue),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Chỉ hiển thị khu vực gần đúng trên tin đăng',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 18
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(-10, size.height * .42)
      ..cubicTo(
        size.width * .25,
        size.height * .2,
        size.width * .55,
        size.height * .55,
        size.width + 10,
        size.height * .25,
      );
    canvas.drawPath(path, road);
    final line = Paint()
      ..color = const Color(0xFFBED3EF)
      ..strokeWidth = 7;
    for (final x in [45.0, 165.0, 290.0]) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AvailabilityStep extends StatelessWidget {
  const _AvailabilityStep({required this.selected, required this.onToggle});

  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    const slots = [
      '08:00 – 10:00',
      '10:00 – 12:00',
      '14:00 – 16:00',
      '18:00 – 20:00',
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
      children: [
        Text(
          'Khi nào bạn có thể gặp?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        const Text(
          'Chọn nhiều khung giờ để giao dịch nhanh hơn.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 24),
        Text('Ngày có thể gặp', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(5, (index) {
            final active = index == 2;
            return Container(
              width: 54,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: active ? AppColors.blue : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: active ? AppColors.blue : AppColors.line,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    ['T4', 'T5', 'T6', 'T7', 'CN'][index],
                    style: TextStyle(
                      fontSize: 10,
                      color: active ? Colors.white : AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${5 + index}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : AppColors.navy,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 28),
        Text(
          'Khung giờ ngày 05/11',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 3.2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: slots.map((slot) {
            final active = selected.contains(slot);
            return InkWell(
              onTap: () => onToggle(slot),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? AppColors.blueSoft : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: active ? AppColors.blue : AppColors.line,
                    width: active ? 2 : 1,
                  ),
                ),
                child: Text(
                  slot,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: active ? AppColors.blue : AppColors.muted,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.greenSoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_month_outlined, color: AppColors.green),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selected.length} khung giờ đã chọn',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.green,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Người mua có thể đề xuất thời gian khác.',
                      style: TextStyle(fontSize: 10, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PreviewView extends StatelessWidget {
  const _PreviewView({
    required this.draft,
    required this.isEditing,
    required this.onBack,
    required this.onPublish,
  });

  final CreateListingDraft draft;
  final bool isEditing;
  final VoidCallback onBack;
  final VoidCallback? onPublish;

  String get _price {
    if (draft.mode == ExchangeMode.giveAway) return 'Miễn phí';
    if (draft.price == null) return 'Thỏa thuận';
    final value = draft.price.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return '$valueđ';
  }

  String get _modeLabel => switch (draft.mode) {
    ExchangeMode.sell => 'Bán',
    ExchangeMode.giveAway => 'Tặng',
    ExchangeMode.swap => 'Đổi',
    ExchangeMode.borrow => 'Cho mượn',
  };

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              ),
              Text(
                'Xem trước',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const Spacer(),
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
            children: [
              ProductPhoto(
                imageUrl: draft.imagePaths.first,
                width: double.infinity,
                height: 245,
                borderRadius: 20,
              ),
              const SizedBox(height: 20),
              Text(
                draft.title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _price,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.green,
                      ),
                    ),
                  ),
                  _Pill(label: _modeLabel, color: AppColors.blue),
                ],
              ),
              const SizedBox(height: 15),
              Align(
                alignment: Alignment.centerLeft,
                child: _Pill(
                  label: draft.conditionLabel,
                  color: AppColors.green,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                draft.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 22),
              const Divider(),
              const SizedBox(height: 14),
              const Text(
                'Điểm nhận đồ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.map_outlined, color: AppColors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          draft.location,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Điểm gặp an toàn trong khuôn viên',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.green),
            onPressed: onPublish,
            child: Text(
              onPublish == null
                  ? 'Đang lưu…'
                  : isEditing
                  ? 'Lưu thay đổi'
                  : 'Đăng tin ngay',
            ),
          ),
        ),
      ],
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
    ),
  );
}

class PublishedListingView extends StatelessWidget {
  const PublishedListingView({
    super.key,
    required this.listing,
    required this.store,
    required this.isEditing,
    required this.onManage,
    required this.onCreateAnother,
  });

  final Listing listing;
  final MarketplaceStore store;
  final bool isEditing;
  final VoidCallback onManage;
  final VoidCallback onCreateAnother;

  Color get _statusColor => switch (listing.status) {
    ListingStatus.active => AppColors.green,
    ListingStatus.hidden => AppColors.amber,
    ListingStatus.sold => AppColors.muted,
  };

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 116,
                  height: 116,
                  decoration: const BoxDecoration(
                    color: AppColors.greenSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  isEditing
                      ? 'Đã cập nhật tin đăng!'
                      : 'Tin đăng đã được xuất bản!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  isEditing
                      ? '${listing.title} đã được lưu với thông tin mới.'
                      : '${listing.title} đã xuất hiện trong cộng đồng Đại học ABC và sẵn sàng nhận đề nghị.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      ProductPhoto(
                        imageUrl: listing.imageUrls.first,
                        width: 92,
                        height: 92,
                        borderRadius: 16,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              listing.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              listing.formattedPrice,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.green,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _Pill(
                                label: listing.statusLabel,
                                color: _statusColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ItemDetailScreen(listing: listing, store: store),
                    ),
                  ),
                  child: const Text('Xem tin đăng'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onManage,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: const BorderSide(color: AppColors.blue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    isEditing ? 'Quay lại quản lý' : 'Quản lý tin của tôi',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (!isEditing)
                  TextButton(
                    onPressed: onCreateAnother,
                    child: const Text(
                      'Tạo thêm một tin khác',
                      style: TextStyle(fontWeight: FontWeight.w700),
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
