import '../../../core/theme/appearance.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../safety/application/report_store.dart';
import '../../safety/domain/report_models.dart';
import '../../safety/presentation/report_screen.dart';
import '../application/messaging_store.dart';
import '../domain/messaging_models.dart';

class ConversationSafetyScreen extends StatefulWidget {
  const ConversationSafetyScreen({
    super.key,
    required this.conversationId,
    required this.messagingStore,
    required this.reportStore,
  });

  final String conversationId;
  final MessagingStore messagingStore;
  final ReportStore reportStore;

  @override
  State<ConversationSafetyScreen> createState() =>
      _ConversationSafetyScreenState();
}

class _ConversationSafetyScreenState extends State<ConversationSafetyScreen> {
  final Set<ReportReason> _quickReasons = {ReportReason.scam};

  void _openReport(Conversation conversation) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportScreen(
          store: widget.reportStore,
          targetType: ReportTargetType.conversation,
          targetId: conversation.id,
          targetLabel:
              'Cuộc trò chuyện với ${conversation.participant.displayName}',
        ),
      ),
    );
  }

  Future<void> _toggleBlock(Conversation conversation) async {
    if (!conversation.isBlocked) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(Icons.block_rounded, color: context.alertTone),
          title: Text('Chặn ${conversation.participant.displayName}?'),
          content: const Text(
            'Hai bên sẽ không thể tiếp tục nhắn tin trên mọi tin đăng.',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.palette.error,
                foregroundColor: context.palette.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Chặn'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (!await widget.messagingStore.block(conversation.id) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không cập nhật được. Hãy thử lại.')),
      );
    }
  }

  bool _sending = false;
  Future<void> _submitQuickReport(Conversation conversation) async {
    if (_sending) return;
    setState(() => _sending = true);
    final reason = _quickReasons.isEmpty
        ? ReportReason.unsafeBehavior
        : _quickReasons.first;
    try {
      await widget.reportStore.submit(
        targetType: ReportTargetType.user,
        targetId: conversation.participant.id,
        reason: reason,
        details: _quickReasons.map((r) => r.label).join(', '),
        attachmentPaths: const [],
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chưa gửi được báo cáo. Thử lại nhé.')),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Đã gửi báo cáo nhanh.')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: widget.messagingStore,
        builder: (_, _) {
          final conversation = widget.messagingStore.conversationById(
            widget.conversationId,
          );
          if (conversation == null) return const SizedBox.shrink();
          final participant = conversation.participant;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 18, 8),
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
                        'An toàn cuộc trò chuyện',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.palette.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: context.panel(AppColors.blueSoft),
                            child: Text(
                              participant.initials,
                              style: TextStyle(
                                color: context.palette.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  participant.displayName,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 7),
                                if (participant.verified)
                                  const _VerifiedBadge(),
                              ],
                            ),
                          ),
                          if (participant.transactionCount > 0)
                            Text(
                              '${participant.rating.toStringAsFixed(1)} ★',
                              style: const TextStyle(
                                color: AppColors.amber,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Công cụ an toàn',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 14),
                    _SafetyAction(
                      icon: conversation.isBlocked
                          ? Icons.lock_open_rounded
                          : Icons.block_rounded,
                      color: context.alertTone,
                      title: conversation.isBlocked
                          ? 'Bỏ chặn ${participant.displayName}'
                          : 'Chặn ${participant.displayName}',
                      subtitle: conversation.isBlocked
                          ? 'Cho phép hai bên nhắn tin trở lại'
                          : 'Chặn tin nhắn giữa hai tài khoản',
                      onTap: () => _toggleBlock(conversation),
                    ),
                    const SizedBox(height: 12),
                    if (widget.messagingStore.publishedRoom(conversation.id))
                      _SafetyAction(
                        icon: Icons.outlined_flag_rounded,
                        color: AppColors.amber,
                        title: 'Báo cáo cuộc trò chuyện',
                        subtitle: 'Chỉ gửi mô tả bạn nhập và mã hội thoại',
                        onTap: () => _openReport(conversation),
                      ),
                    const SizedBox(height: 28),
                    Text(
                      'Lý do báo cáo nhanh',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    ...[
                      ReportReason.scam,
                      ReportReason.harassment,
                      ReportReason.missedMeeting,
                      ReportReason.unsafeBehavior,
                    ].map(
                      (reason) => CheckboxListTile(
                        value: _quickReasons.contains(reason),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: context.alertTone,
                        title: Text(
                          reason.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onChanged: (_) => setState(() {
                          if (!_quickReasons.add(reason)) {
                            _quickReasons.remove(reason);
                          }
                        }),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.panel(AppColors.blueSoft),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            color: context.palette.primary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Trong trường hợp khẩn cấp, hãy liên hệ bảo vệ trường.',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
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
                  onPressed: _sending || _quickReasons.isEmpty
                      ? null
                      : () => _submitQuickReport(conversation),
                  child: const Text('Báo cáo người dùng'),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: context.panel(AppColors.greenSoft),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      'Đã xác minh',
      style: TextStyle(
        fontSize: 9,
        color: context.positive,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _SafetyAction extends StatelessWidget {
  const _SafetyAction({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color == context.alertTone
            ? context.panel(AppColors.peach)
            : context.palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color == context.alertTone
              ? const Color(0xFFFFCACA)
              : context.borderTone,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: .12),
            foregroundColor: color,
            child: Icon(icon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w800, color: color),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: context.palette.onSurfaceVariant,
                  ),
                ),
              ],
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
