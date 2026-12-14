import '../application/listing_ai.dart';
import '../../marketplace/data/cover_palette.dart';
import 'listing_ai_review.dart';
import '../../campus/campus_point.dart';
import '../../campus/campus_map.dart';
import '../../../core/theme/appearance.dart';

import 'dart:math' show Random;

import 'package:firebase_core/firebase_core.dart';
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
    this.analyze = analyzeListingPhoto,
  });

  final MarketplaceStore store;
  final Listing? listingToEdit;
  final Future<PhotoIdeas> Function(String) analyze;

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
  String? _tonePath;
  CoverTone? _tone;
  bool _categoryChosen = false;
  bool _conditionChosen = false;
  bool _assisted = false;
  bool _picking = false;
  String? get _cardColor =>
      _tonePath == _draft.imagePaths.firstOrNull ? _tone?.hex : null;

  Future<void> _assist() async {
    if (_picking) return;
    _picking = true;
    FocusScope.of(context).unfocus();
    try {
      final existing = _draft.imagePaths.firstOrNull;
      String? source = existing;
      if (source == null || source.startsWith('http')) {
        if (_draft.imagePaths.length >= 5) {
          _message('Hãy chọn một ảnh bìa từ máy ở bước Quản lý ảnh.');
          return;
        }
        final option = await showModalBottomSheet<int>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22),
                    child: Text(
                      'AI phân tích trên thiết bị. Ảnh chỉ được thêm vào tin khi bạn áp dụng. Nếu đã có bìa, ảnh mới sẽ được thêm ở cuối.',
                    ),
                  ),
                  for (final (i, icon, label) in [
                    (0, Icons.photo_library_outlined, 'Chọn ảnh từ máy'),
                    (1, Icons.camera_alt_outlined, 'Chụp ảnh món đồ'),
                    (2, Icons.science_outlined, 'Thử ảnh đèn bàn'),
                  ])
                    ListTile(
                      leading: Icon(icon),
                      title: Text(label),
                      onTap: () => Navigator.pop(c, i),
                    ),
                ],
              ),
            ),
          ),
        );
        if (!mounted || option == null) return;
        source = option == 2
            ? _demoImage
            : (await _picker.pickImage(
                source: option == 0 ? ImageSource.gallery : ImageSource.camera,
                maxWidth: 2160,
                maxHeight: 2160,
                requestFullMetadata: false,
              ))?.path;
      }
      if (!mounted || source == null) return;
      final path = source;
      final beforeTitle = _titleController.text,
          beforeBody = _descriptionController.text;
      final result = await Navigator.push<ListingEdits>(
        context,
        MaterialPageRoute(
          builder: (_) => ListingAiReview(
            path: path,
            analyze: widget.analyze,
            title: beforeTitle,
            description: beforeBody,
            category: _draft.category,
            protectCategory: _isEditing || _categoryChosen,
            existingTone: _cardColor ?? widget.listingToEdit?.cardColor,
            isCover: existing == null || existing == path,
          ),
        ),
      );
      if (!mounted || result == null) return;
      setState(() {
        if (!_draft.imagePaths.contains(path)) _draft.imagePaths.add(path);
        if (_titleController.text == beforeTitle) {
          _titleController.text = result.title;
        }
        if (_descriptionController.text == beforeBody) {
          _descriptionController.text = result.description;
        }
        _draft.title = _titleController.text.trim();
        _draft.description = _descriptionController.text.trim();
        _draft.category = result.category;
        _categoryChosen = true;
        _assisted = true;
        if (result.tone != null) {
          _tonePath = path;
          _tone = result.tone;
        }
      });
      _message('Đã cập nhật bản nháp. Hãy kiểm tra lại trước khi đăng.');
    } catch (_) {
      if (mounted) {
        _message('Không mở được ảnh. Bạn vẫn có thể nhập tin thủ công.');
      }
    } finally {
      _picking = false;
    }
  }

  Listing? _publishedListing;
  bool _saving = false;
  static String _newId() =>
      'user-${List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, "0")).join()}';
  static final _random = Random.secure();
  String _draftListingId = _newId();
  DateTime? _createdAt;
  UploadTask? _upload;
  int _done = 0;
  bool _retry = false;

  bool get _isEditing => widget.listingToEdit != null;

  @override
  void initState() {
    super.initState();
    final listing = widget.listingToEdit;
    if (listing == null) return;
    _conditionChosen = true;
    _draft.loadFrom(listing);
    _titleController.text = listing.title;
    _priceController.text = listing.price?.toString() ?? '';
    _descriptionController.text = listing.description;
  }

  @override
  void dispose() {
    _upload?.cancel();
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
    if (_step == 3 && _draft.imagePaths.isEmpty) {
      _message('Hãy thêm ít nhất một ảnh cho món đồ.');
      return;
    }
    if (_step == 1) {
      if (_draft.mode == ExchangeMode.swap && _draft.swapFor.isEmpty) {
        _message('Nhập món bạn muốn đổi.');
        return;
      }
      if (_draft.mode == ExchangeMode.borrow &&
          (_draft.loanPeriod.isEmpty || _draft.returnTerms.isEmpty)) {
        _message('Nhập thời hạn và điều kiện trả.');
        return;
      }
      final priceText = _priceController.text.replaceAll(RegExp(r'[^0-9]'), '');
      if (_titleController.text.trim().length < 5) {
        _message('Tiêu đề cần có ít nhất 5 ký tự.');
        return;
      }
      if (_descriptionController.text.trim().length < 12) {
        _message('Mô tả thêm một chút để người mua hiểu món đồ nhé.');
        return;
      }
      if (_draft.needsPrice && (int.tryParse(priceText) ?? 0) <= 0) {
        _message('Hãy nhập giá bán cho món đồ.');
        return;
      }
      _draft
        ..title = _titleController.text.trim()
        ..description = _descriptionController.text.trim()
        ..price = _draft.needsPrice ? int.tryParse(priceText) : null;
    }
    if ((_step == 1 || _step == 3) && _assisted && !_conditionChosen) {
      setState(() => _step = 1);
      _message('Bạn hãy tự chọn tình trạng thực tế của món đồ.');
      return;
    }
    if (_step == 4 && _draft.availability.isEmpty) {
      _message('Hãy chọn ít nhất một khung giờ có thể gặp.');
      return;
    }
    setState(() => _step++);
  }

  Future<void> _pickFromGallery() async {
    Navigator.of(context).pop();
    final remaining = 5 - _draft.imagePaths.length;
    if (remaining <= 0) return;
    if (remaining == 1) {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2160,
        maxHeight: 2160,
      );
      if (mounted && file != null && _draft.imagePaths.length < 5) {
        setState(() => _draft.imagePaths.add(file.path));
      }
      return;
    }
    final images = await _picker.pickMultiImage(
      maxWidth: 2160,
      maxHeight: 2160,
      limit: remaining,
    );
    if (!mounted || images.isEmpty) return;
    setState(
      () => _draft.imagePaths.addAll(
        images.take(remaining).map((file) => file.path),
      ),
    );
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
      backgroundColor: context.palette.surface,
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
      functionality:
          widget.listingToEdit?.conditionDetail.functionality ??
          'Hỏi người đăng để kiểm tra chức năng',
      appearance: _draft.conditionLabel,
      accessories: 'Theo mô tả của người đăng',
      cleanliness:
          widget.listingToEdit?.conditionDetail.cleanliness ??
          'Chưa cung cấp thông tin vệ sinh',
      score: _draft.condition == ItemCondition.newItem ? 5 : 4,
    );
    final existing = widget.listingToEdit;
    if (existing != null) {
      return existing.copyWith(
        cardColor: _cardColor,
        title: _draft.title,
        description: _draft.description,
        imageUrls: List.unmodifiable(_draft.imagePaths),
        price: _draft.price,
        clearPrice: !_draft.needsPrice,
        category: _draft.category,
        condition: _draft.condition,
        conditionLabel: _draft.conditionLabel,
        exchangeModes: [_draft.mode],
        availability: _draft.availability.toList()..sort(),
        swapFor: _draft.mode == ExchangeMode.swap ? _draft.swapFor : '',
        loanPeriod: _draft.mode == ExchangeMode.borrow ? _draft.loanPeriod : '',
        returnTerms: _draft.mode == ExchangeMode.borrow
            ? _draft.returnTerms
            : '',
        distanceKm:
            CampusPoint.named(_draft.location)?.campusKm ?? existing.distanceKm,
        location: _draft.location,
        conditionDetail: conditionDetail,
      );
    }
    return Listing(
      id: _draftListingId,
      cardColor: _cardColor,
      title: _draft.title,
      description: _draft.description,
      imageUrls: List.unmodifiable(_draft.imagePaths),
      price: _draft.price,
      category: _draft.category,
      condition: _draft.condition,
      conditionLabel: _draft.conditionLabel,
      exchangeModes: [_draft.mode],
      availability: _draft.availability.toList()..sort(),
      swapFor: _draft.mode == ExchangeMode.swap ? _draft.swapFor : '',
      loanPeriod: _draft.mode == ExchangeMode.borrow ? _draft.loanPeriod : '',
      returnTerms: _draft.mode == ExchangeMode.borrow ? _draft.returnTerms : '',
      distanceKm: CampusPoint.named(_draft.location)?.campusKm ?? 0,
      location: _draft.location,
      point: CampusPoint.named(_draft.location),
      seller: widget.store.currentSeller,
      createdAt: _createdAt ??= DateTime.now(),
      featured: true,
      conditionDetail: conditionDetail,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    _done = 0;
    _upload = UploadTask((done, total) {
      if (mounted) setState(() => _done = done);
    });
    setState(() => _saving = true);
    final listing = _buildListing();
    try {
      final saved = _isEditing
          ? await widget.store.updateListing(listing, task: _upload)
                ? widget.store.listingById(listing.id)
                : null
          : await widget.store.publishListing(listing, task: _upload);
      if (!mounted) return;
      if (saved == null) {
        _message('Chưa lưu được tin. Hãy đợi đồng bộ và thử lại.');
        return;
      }
      setState(() => _publishedListing = saved);
    } on PhotoUploadException catch (error) {
      if (mounted) _message(error.message);
    } on FirebaseException catch (error) {
      if (mounted) {
        _message(
          error.code == 'permission-denied'
              ? 'Không thể lưu tin. Kiểm tra quyền sở hữu và thông tin đã nhập.'
              : 'Chưa đồng bộ được tin. Kiểm tra kết nối và thử lại.',
        );
      }
    } catch (_) {
      if (mounted) {
        _message('Chưa lưu được tin hoặc ảnh. Kiểm tra kết nối và thử lại.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _upload = null;
          _retry = _publishedListing == null;
          _saving = false;
        });
      }
    }
  }

  void _startAgain() {
    _draftListingId = _newId();
    _createdAt = null;
    _retry = false;
    _draft.reset();
    _tonePath = null;
    _tone = null;
    _categoryChosen = false;
    _conditionChosen = false;
    _assisted = false;
    _titleController.clear();
    _priceController.clear();
    _descriptionController.clear();
    setState(() {
      _step = 0;
      _publishedListing = null;
    });
  }

  Future<void> _openMyListings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MyListingsScreen(store: widget.store),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_publishedListing != null) {
      final current = widget.store.listingById(_publishedListing!.id);
      if (current == null) {
        return Center(
          child: FilledButton(
            onPressed: _isEditing ? () => Navigator.pop(context) : _startAgain,
            child: Text(_isEditing ? 'Quay lại' : 'Tạo tin mới'),
          ),
        );
      }
      return PublishedListingView(
        listing: current,
        store: widget.store,
        isEditing: _isEditing,
        onManage: _isEditing
            ? () => Navigator.of(context).pop()
            : _openMyListings,
        onCreateAnother: _startAgain,
      );
    }
    if (_step == 5) {
      return PopScope(
        canPop: !_saving,
        child: _PreviewView(
          draft: _draft,
          isEditing: _isEditing,
          onBack: _saving ? null : _back,
          done: _done,
          retry: _retry,
          onCancel: () => _upload?.cancel(),
          onPublish: _saving ? null : _save,
        ),
      );
    }
    final titles = [
      _isEditing ? 'Chỉnh sửa tin' : 'Tạo tin đăng',
      'Thông tin món đồ',
      'Danh mục',
      'Quản lý ảnh',
      'Điểm nhận và giờ gặp',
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
              child: Text(
                const [
                  'Nhập thông tin',
                  'Chọn danh mục',
                  'Thêm ảnh',
                  'Chọn điểm nhận',
                  'Xem trước tin đăng',
                ][_step],
              ),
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
    2 => _CategoryStep(
      value: _draft.category,
      onChanged: (value) => setState(() {
        _draft.category = value;
        _categoryChosen = true;
      }),
    ),
    3 => _PhotosStep(
      assist: _assist,
      paths: _draft.imagePaths,
      onMove: (a, b) => setState(() => _draft.movePhoto(a, b)),
      onAdd: _showImageSource,
      onRemove: (index) => setState(() => _draft.imagePaths.removeAt(index)),
    ),
    1 => _DetailsStep(
      assist: _assist,
      draft: _draft,
      showCondition: !_assisted || _conditionChosen,
      onCondition: (value) => setState(() {
        _draft.condition = value;
        _conditionChosen = true;
      }),
      mode: _draft.mode,
      titleController: _titleController,
      priceController: _priceController,
      descriptionController: _descriptionController,
    ),
    _ => _LocationStep(
      value: _draft.location,
      onChanged: (value) => setState(() => _draft.location = value),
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
              '$step/6',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.palette.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: step / 6,
            minHeight: 6,
            backgroundColor: context.borderTone,
            color: context.palette.primary,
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
        context.palette.primary,
      ),
      (
        ExchangeMode.giveAway,
        Icons.card_giftcard_rounded,
        'Tặng',
        'Chuyển miễn phí cho sinh viên khác',
        context.positive,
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
        (context.night ? AppColors.lavender : AppColors.purple),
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
        Text(
          'Có thể thay đổi lựa chọn trước khi xuất bản.',
          style: TextStyle(
            color: context.palette.onSurfaceVariant,
            fontSize: 12,
          ),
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
            color: context.panel(AppColors.blueSoft),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: context.palette.primary,
                size: 20,
              ),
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
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selected
            ? context.panel(AppColors.blueSoft)
            : context.palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? context.palette.primary : context.borderTone,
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
            color: selected ? context.palette.primary : context.borderTone,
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
              color: context.palette.primary,
              onTap: () => onChanged(item.$1),
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotosStep extends StatelessWidget {
  final VoidCallback assist;
  const _PhotosStep({
    required this.assist,
    required this.paths,
    required this.onMove,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> paths;
  final void Function(int, int) onMove;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
    children: [
      Text('Thêm hình ảnh', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 5),
      Text(
        'Tối đa 5 ảnh. Chạm vào ảnh nhỏ để đặt làm bìa.',
        style: TextStyle(fontSize: 12, color: context.palette.onSurfaceVariant),
      ),
      const SizedBox(height: 20),
      if (paths.isNotEmpty && !paths.first.startsWith('http'))
        TextButton.icon(
          onPressed: assist,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Gợi ý từ ảnh bìa'),
        ),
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
                      color: context.panel(AppColors.blueSoft),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.palette.primary),
                    ),
                    child: Icon(
                      Icons.add_photo_alternate_outlined,
                      color: context.palette.primary,
                    ),
                  ),
                );
              }
              return GestureDetector(
                onTap: () => onMove(index, 0),
                child: Stack(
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
                    if (index == 0)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: _Pill(
                          label: 'Bìa',
                          color: context.palette.primary,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
      if (paths.length > 1) ...[
        const SizedBox(height: 12),
        for (final (i, path) in paths.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ProductPhoto(
              imageUrl: path,
              width: 44,
              height: 44,
              borderRadius: 10,
            ),
            title: Text(i == 0 ? 'Ảnh bìa' : 'Ảnh ${i + 1}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Đưa lên',
                  onPressed: i == 0 ? null : () => onMove(i, i - 1),
                  icon: const Icon(Icons.arrow_upward),
                ),
                IconButton(
                  tooltip: 'Đưa xuống',
                  onPressed: i == paths.length - 1
                      ? null
                      : () => onMove(i, i + 1),
                  icon: const Icon(Icons.arrow_downward),
                ),
              ],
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
        color: context.panel(AppColors.blueSoft),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.palette.primary, width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: context.palette.surface,
            child: Icon(
              Icons.photo_camera_outlined,
              size: 38,
              color: context.palette.primary,
            ),
          ),
          SizedBox(height: 15),
          Text(
            'Chụp ảnh hoặc tải lên',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: context.palette.primary,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tối đa 5 ảnh · PNG hoặc JPG',
            style: TextStyle(
              fontSize: 11,
              color: context.palette.onSurfaceVariant,
            ),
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
    color: context.palette.surface,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(compact ? 4 : 7),
        child: Icon(
          Icons.close_rounded,
          size: compact ? 15 : 19,
          color: context.alertTone,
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
        CircleAvatar(
          radius: 10,
          backgroundColor: context.panel(AppColors.greenSoft),
          child: Icon(Icons.check_rounded, size: 14, color: context.positive),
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
  final CreateListingDraft draft;
  final ValueChanged<ItemCondition> onCondition;
  final bool showCondition;
  final VoidCallback assist;
  const _DetailsStep({
    required this.assist,
    required this.draft,
    required this.onCondition,
    required this.showCondition,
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
      Card(
        color: context.panel(AppColors.lavender),
        margin: const EdgeInsets.only(bottom: 14),
        child: ListTile(
          onTap: assist,
          leading: const Icon(Icons.auto_awesome_rounded),
          title: const Text(
            'Gợi ý bằng AI',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            draft.imagePaths.isEmpty
                ? 'Chọn ảnh · Xử lý trên máy'
                : 'Dùng ảnh bìa từ máy · Duyệt trước khi áp dụng',
          ),
          trailing: const Icon(Icons.chevron_right),
        ),
      ),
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
      const _FieldLabel('TÌNH TRẠNG'),
      Wrap(
        spacing: 8,
        children: [
          for (final condition in ItemCondition.values)
            ChoiceChip(
              label: Text(
                const [
                  'Mới',
                  'Như mới',
                  'Tốt',
                  'Đã qua sử dụng',
                ][condition.index],
              ),
              selected: showCondition && condition == draft.condition,
              onSelected: (_) => onCondition(condition),
            ),
        ],
      ),
      if (mode == ExchangeMode.swap)
        TextFormField(
          initialValue: draft.swapFor,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Món muốn đổi'),
          onChanged: (v) => draft.swapFor = v.trim(),
        ),
      if (mode == ExchangeMode.borrow) ...[
        TextFormField(
          initialValue: draft.loanPeriod,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Thời hạn',
            hintText: '3 ngày kể từ lúc nhận',
          ),
          onChanged: (v) => draft.loanPeriod = v.trim(),
        ),
        TextFormField(
          initialValue: draft.returnTerms,
          maxLength: 240,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Điều kiện trả'),
          onChanged: (v) => draft.returnTerms = v.trim(),
        ),
      ],
      const SizedBox(height: 16),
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
          color: context.panel(AppColors.blueSoft),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lightbulb_outline_rounded,
              color: context.palette.primary,
            ),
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
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: context.palette.onSurfaceVariant,
      ),
    ),
  );
}

class _LocationStep extends StatelessWidget {
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  const _LocationStep({
    required this.selected,
    required this.onToggle,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
      children: [
        Text(
          'Chọn điểm giao nhận',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        CampusPicker(value: value, onChanged: onChanged),
        const SizedBox(height: 14),
        Row(
          children: [
            Icon(Icons.check_box_rounded, color: context.palette.primary),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Điểm nhận và khung giờ sẽ hiển thị trên tin đăng',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _AvailabilityStep(selected: selected, onToggle: onToggle),
      ],
    );
  }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Khi nào bạn có thể gặp?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Chọn nhiều khung giờ để giao dịch nhanh hơn.',
          style: TextStyle(
            fontSize: 12,
            color: context.palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisExtent: 48,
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
                  color: active
                      ? context.panel(AppColors.blueSoft)
                      : context.palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: active
                        ? context.palette.primary
                        : context.borderTone,
                    width: active ? 2 : 1,
                  ),
                ),
                child: Text(
                  slot,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? context.palette.primary
                        : context.palette.onSurfaceVariant,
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
            color: context.panel(AppColors.greenSoft),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_month_outlined, color: context.positive),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selected.length} khung giờ đã chọn',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.positive,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Người mua có thể đề xuất thời gian khác.',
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
    required this.onCancel,
    required this.done,
    required this.retry,
  });

  final CreateListingDraft draft;
  final bool isEditing;
  final VoidCallback? onBack;
  final VoidCallback onCancel;
  final int done;
  final bool retry;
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
              SizedBox(
                height: 245,
                child: PageView(
                  children: [
                    for (final path in draft.imagePaths)
                      ProductPhoto(imageUrl: path, borderRadius: 20),
                  ],
                ),
              ),
              Text('${draft.imagePaths.length} ảnh · ${draft.category}'),
              if (draft.mode == ExchangeMode.swap)
                Text('Món muốn đổi · ${draft.swapFor}'),
              if (draft.mode == ExchangeMode.borrow)
                Text(
                  'Thời hạn · ${draft.loanPeriod}\nĐiều kiện trả · ${draft.returnTerms}',
                ),
              Text(
                'Giờ gặp · ${(draft.availability.toList()..sort()).join(", ")}',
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
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: context.positive,
                      ),
                    ),
                  ),
                  _Pill(label: _modeLabel, color: context.palette.primary),
                ],
              ),
              const SizedBox(height: 15),
              Align(
                alignment: Alignment.centerLeft,
                child: _Pill(
                  label: draft.conditionLabel,
                  color: context.positive,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                draft.description,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: context.palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),
              const Divider(),
              const SizedBox(height: 14),
              Text(
                'Điểm nhận đồ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: context.palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.map_outlined, color: context.palette.primary),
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
                        Text(
                          'Điểm gặp an toàn trong khuôn viên',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.palette.onSurfaceVariant,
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
        if (onPublish == null) ...[
          LinearProgressIndicator(
            value: done == draft.imagePaths.length
                ? null
                : done / draft.imagePaths.length,
          ),
          if (done < draft.imagePaths.length)
            TextButton(
              onPressed: onCancel,
              child: Text(
                'Đang xử lý ảnh ${done + 1}/${draft.imagePaths.length} · Hủy',
              ),
            ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.positive,
              foregroundColor: context.night
                  ? AppColors.forest
                  : AppColors.cream,
            ),
            onPressed: onPublish,
            child: Text(
              onPublish == null
                  ? (done == draft.imagePaths.length
                        ? 'Đang xác nhận…'
                        : 'Đang tải ảnh…')
                  : retry
                  ? 'Thử lại'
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

  Color _statusTone(BuildContext context) => switch (listing.status) {
    ListingStatus.active => context.positive,
    ListingStatus.hidden => AppColors.amber,
    ListingStatus.sold => context.palette.onSurfaceVariant,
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
                  isEditing || listing.status != ListingStatus.active
                      ? 'Đã cập nhật tin đăng!'
                      : 'Tin đăng đã được xuất bản!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  isEditing || listing.status != ListingStatus.active
                      ? '${listing.title} đã được lưu với thông tin mới.'
                      : '${listing.title} đã xuất hiện trên bảng tin ReLoop và sẵn sàng nhận đề nghị.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: context.palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.palette.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: context.borderTone),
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
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: context.positive,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _Pill(
                                label: listing.statusLabel,
                                color: _statusTone(context),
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
                    backgroundColor: context.positive,
                    foregroundColor: context.night
                        ? AppColors.forest
                        : AppColors.cream,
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
                    side: BorderSide(color: context.palette.primary),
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
