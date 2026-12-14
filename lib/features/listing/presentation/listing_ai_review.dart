import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../marketplace/data/cover_palette.dart';
import '../../marketplace/domain/listing_search.dart';
import '../application/listing_ai.dart';

typedef ListingEdits = ({
  String title,
  String description,
  String category,
  CoverTone? tone,
});

class ListingAiReview extends StatefulWidget {
  const ListingAiReview({
    super.key,
    required this.path,
    required this.analyze,
    required this.title,
    required this.description,
    required this.category,
    required this.protectCategory,
    required this.isCover,
    this.existingTone,
  });
  final String path, title, description, category;
  final bool protectCategory, isCover;
  final String? existingTone;
  final Future<PhotoIdeas> Function(String) analyze;
  @override
  State<ListingAiReview> createState() => _ListingAiReviewState();
}

class _ListingAiReviewState extends State<ListingAiReview> {
  late final title = TextEditingController(text: widget.title);
  late final body = TextEditingController(text: widget.description);
  final tags = TextEditingController();
  late String category = widget.category;
  late CoverTone? tone = CoverTone.parse(widget.existingTone);
  late bool protectTitle = widget.title.isNotEmpty,
      protectBody = widget.description.isNotEmpty,
      protectCategory = widget.protectCategory;
  bool protectTags = false, loading = true, failed = false;
  ProductHint? selected;
  PhotoIdeas? ideas;
  @override
  void initState() {
    super.initState();
    analyze();
  }

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    tags.dispose();
    super.dispose();
  }

  Future<void> analyze() async {
    try {
      final result = await widget
          .analyze(widget.path)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      ideas = result;
      tone ??= result.tone;
      if (!result.uncertain && result.options.isNotEmpty) {
        choose(result.options.first);
      }
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => loading = false);
  }

  void choose(ProductHint hint) {
    selected = hint;
    if (!protectTitle) title.text = hint.name;
    if (!protectBody) body.text = hint.description;
    if (!protectCategory) category = hint.category;
    if (!protectTags && !protectBody) tags.text = hint.tags;
    tone ??= CoverTone.fallback(hint.category);
  }

  void apply() {
    final keywords = tags.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .join(', ');
    final combined = [
      if (body.text.isNotEmpty) body.text,
      if (keywords.isNotEmpty) 'Từ khóa: $keywords',
    ].join('\n');
    if (combined.length > 500 ||
        (title.text != widget.title && title.text.trim().length < 5) ||
        (body.text != widget.description && body.text.trim().length < 12)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tiêu đề cần ít nhất 5 ký tự, mô tả từ 12 đến 500 ký tự gồm cả từ khóa.',
          ),
        ),
      );
      return;
    }
    Navigator.pop<ListingEdits>(context, (
      title: title.text,
      description: combined,
      category: category,
      tone: widget.isCover ? tone : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final result = ideas;
    final choices = {...?result?.options, ...products.values};
    return Scaffold(
      appBar: AppBar(title: const Text('Gợi ý từ ảnh')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  ProductPhoto(imageUrl: widget.path, width: 82, height: 92),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI trên thiết bị',
                          style: TextStyle(
                            color: AppColors.lime,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Ảnh không được gửi đi để phân tích. Hãy kiểm tra trước khi dùng.',
                          style: TextStyle(color: AppColors.paper),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (loading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text('Đang nhận diện món đồ…'),
            ] else if (failed) ...[
              const Text(
                'Không phân tích được ảnh. Bản nháp của bạn vẫn được giữ nguyên.',
              ),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    loading = true;
                    failed = false;
                  });
                  analyze();
                },
                child: const Text('Thử lại'),
              ),
            ] else if (result != null) ...[
              Text(
                result.uncertain
                    ? 'Chưa nhận diện chắc chắn. Bạn chọn loại món hoặc tự điền bên dưới.'
                    : 'AI nhận diện được · ${result.options.first.name}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (result.uncertain)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final item in result.options)
                      ActionChip(
                        label: Text(item.name),
                        onPressed: () => setState(() => choose(item)),
                      ),
                  ],
                ),
              DropdownButton<ProductHint>(
                isExpanded: true,
                value: selected,
                hint: const Text('Chọn loại món'),
                items: [
                  for (final item in choices)
                    DropdownMenuItem(value: item, child: Text(item.name)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => choose(v));
                },
              ),
              const Text(
                'Chỉ điền các mục chưa sửa. Giá và tình trạng do bạn tự chọn.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: title,
                onChanged: (_) => protectTitle = true,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Tên món'),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey(category),
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Danh mục'),
                items: [
                  for (final c in {...campusCategories.skip(1), category})
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      category = v;
                      protectCategory = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 18),
              TextField(
                controller: body,
                onChanged: (_) => protectBody = true,
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Mô tả'),
              ),
              TextField(
                controller: tags,
                onChanged: (_) => protectTags = true,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Từ khóa',
                  helperText: 'Phân cách bằng dấu phẩy. Từ khóa được thêm cuối mô tả công khai.',
                  helperMaxLines: 3,
                ),
              ),
              if (widget.isCover) ...[
                const SizedBox(height: 14),
                Text(
                  'Màu nền thẻ sản phẩm',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final t in CoverTone.values)
                      ChoiceChip(
                        label: Text(
                          const [
                            'Bạc hà',
                            'Tím nhạt',
                            'Kem',
                            'San hô',
                            'Da trời',
                            'Hồng',
                          ][t.index],
                          style: const TextStyle(color: AppColors.navy),
                        ),
                        backgroundColor: t.color,
                        selectedColor: t.color,
                        checkmarkColor: AppColors.navy,
                        selected: tone == t,
                        onSelected: (_) => setState(() => tone = t),
                      ),
                  ],
                ),
              ],
            ],
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Quay lại nhập thủ công'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: result == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(14),
              child: FilledButton(
                onPressed: apply,
                child: const Text('Áp dụng vào bản nháp'),
              ),
            ),
    );
  }
}
