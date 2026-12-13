import '../../../core/theme/appearance.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../application/report_store.dart';
import '../domain/report_models.dart';
import 'report_success_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({
    super.key,
    required this.store,
    required this.targetType,
    required this.targetId,
    required this.targetLabel,
  });

  final ReportStore store;
  final ReportTargetType targetType;
  final String targetId;
  final String targetLabel;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _detailsController = TextEditingController();
  final _picker = ImagePicker();
  final List<String> _attachments = [];
  ReportReason? _reason;
  bool _sending = false;

  List<ReportReason> get _reasons => switch (widget.targetType) {
    ReportTargetType.listing => const [
      ReportReason.misleading,
      ReportReason.prohibited,
      ReportReason.scam,
      ReportReason.harassment,
      ReportReason.duplicate,
      ReportReason.other,
    ],
    ReportTargetType.user || ReportTargetType.conversation => const [
      ReportReason.scam,
      ReportReason.harassment,
      ReportReason.missedMeeting,
      ReportReason.unsafeBehavior,
      ReportReason.other,
    ],
  };

  String get _title => switch (widget.targetType) {
    ReportTargetType.listing => 'Báo cáo tin đăng',
    ReportTargetType.user => 'Báo cáo người dùng',
    ReportTargetType.conversation => 'Báo cáo cuộc trò chuyện',
  };

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  void _message(String value) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _pickAttachments() async {
    final remaining = 3 - _attachments.length;
    if (remaining <= 0) {
      _message('Bạn có thể đính kèm tối đa 3 ảnh.');
      return;
    }
    final files = await _picker.pickMultiImage(
      imageQuality: 80,
      limit: remaining,
    );
    if (!mounted || files.isEmpty) return;
    setState(() => _attachments.addAll(files.map((file) => file.path)));
  }

  Future<void> _submit() async {
    if (_sending) return;
    if (_reason == null) {
      _message('Hãy chọn lý do báo cáo.');
      return;
    }
    if (_reason == ReportReason.other &&
        _detailsController.text.trim().length < 10) {
      _message('Hãy mô tả rõ hơn lý do báo cáo.');
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.store.submit(
        targetType: widget.targetType,
        targetId: widget.targetId,
        reason: _reason!,
        details: _detailsController.text,
        attachmentPaths: _attachments,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _sending = false);
        _message('Chưa gửi được. Kiểm tra mạng rồi thử lại.');
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (successContext) => ReportSuccessScreen(
          onDone: () => Navigator.of(successContext).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 18, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                ),
                Expanded(
                  child: Text(
                    _title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              children: [
                Text(
                  'Vì sao bạn báo cáo?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.targetLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.palette.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Người bị báo cáo sẽ không biết ai đã gửi phản hồi.',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                ..._reasons.map(
                  (reason) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ReasonCard(
                      reason: reason,
                      selected: reason == _reason,
                      onTap: () => setState(() => _reason = reason),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Thông tin bổ sung',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _detailsController,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    hintText:
                        'Mô tả chi tiết để đội ngũ xử lý chính xác hơn...',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ảnh đính kèm (${_attachments.length}/3)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: widget.store.supportsAttachments
                          ? _pickAttachments
                          : null,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        widget.store.supportsAttachments
                            ? 'Thêm ảnh'
                            : 'Demo: chỉ văn bản',
                      ),
                    ),
                  ],
                ),
                if (_attachments.isNotEmpty)
                  SizedBox(
                    height: 82,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _attachments.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, index) => Stack(
                        children: [
                          ProductPhoto(
                            imageUrl: _attachments[index],
                            width: 82,
                            height: 82,
                            borderRadius: 14,
                          ),
                          Positioned(
                            top: 3,
                            right: 3,
                            child: InkWell(
                              onTap: () =>
                                  setState(() => _attachments.removeAt(index)),
                              customBorder: const CircleBorder(),
                              child: CircleAvatar(
                                radius: 11,
                                backgroundColor: context.palette.surface,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: context.alertTone,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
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
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Đội ngũ sẽ xem xét trong vòng 24 giờ và có thể liên hệ nếu cần thêm thông tin.',
                          style: TextStyle(fontSize: 11, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.palette.error,
                foregroundColor: context.palette.onError,
              ),
              onPressed: _sending ? null : _submit,
              child: Text(_sending ? 'Đang gửi...' : 'Gửi báo cáo'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReasonCard extends StatelessWidget {
  const _ReasonCard({
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  final ReportReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected
            ? context.panel(AppColors.peach)
            : context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? context.alertTone : context.borderTone,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: selected ? context.alertTone : context.borderTone,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              reason.label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: context.palette.onSurfaceVariant,
          ),
        ],
      ),
    ),
  );
}
