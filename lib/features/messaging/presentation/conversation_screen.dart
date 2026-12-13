import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../../marketplace/presentation/item_detail_screen.dart';
import '../../safety/application/report_store.dart';
import '../application/messaging_store.dart';
import '../domain/messaging_models.dart';
import 'conversation_safety_screen.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({
    super.key,
    required this.conversationId,
    required this.messagingStore,
    required this.marketplaceStore,
    required this.reportStore,
  });

  final String conversationId;
  final MessagingStore messagingStore;
  final MarketplaceStore marketplaceStore;
  final ReportStore reportStore;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  static const _quickReplies = [
    'Sản phẩm này còn không?',
    'Mình có thể xem đồ ở đâu?',
    'Bạn có thể giảm giá không?',
  ];

  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _replyTimer;

  @override
  void initState() {
    super.initState();
    widget.messagingStore.markRead(widget.conversationId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _replyTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _send([String? quickText]) {
    final text = quickText ?? _messageController.text;
    if (!widget.messagingStore.sendMessage(widget.conversationId, text)) return;
    _messageController.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    _replyTimer?.cancel();
    _replyTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      widget.messagingStore.receiveDemoReply(widget.conversationId);
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    });
  }

  void _openSafety() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationSafetyScreen(
          conversationId: widget.conversationId,
          messagingStore: widget.messagingStore,
          reportStore: widget.reportStore,
        ),
      ),
    );
  }

  void _showMore(Conversation conversation) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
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
                leading: Icon(
                  conversation.isMuted
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: AppColors.blue,
                ),
                title: Text(
                  conversation.isMuted ? 'Bật thông báo' : 'Tắt thông báo',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.messagingStore.toggleMuted(conversation.id);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.amber,
                ),
                title: const Text('An toàn cuộc trò chuyện'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openSafety();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.red),
                title: const Text(
                  'Xóa cuộc trò chuyện',
                  style: TextStyle(color: AppColors.red),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _confirmDelete(conversation);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Conversation conversation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa cuộc trò chuyện?'),
        content: const Text(
          'Lịch sử tin nhắn demo sẽ bị xóa khỏi thiết bị này.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    widget.messagingStore.deleteConversation(conversation.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: true,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: Listenable.merge([
          widget.messagingStore,
          widget.marketplaceStore,
        ]),
        builder: (_, _) {
          final conversation = widget.messagingStore.conversationById(
            widget.conversationId,
          );
          if (conversation == null) return const SizedBox.shrink();
          final listing = widget.marketplaceStore.listingById(
            conversation.listingId,
          );
          final messages = widget.messagingStore.messagesFor(conversation.id);
          return Column(
            children: [
              _ConversationHeader(
                conversation: conversation,
                onBack: () => Navigator.of(context).pop(),
                onMore: () => _showMore(conversation),
              ),
              if (listing != null)
                _ListingContextCard(
                  listing: listing,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(
                        listing: listing,
                        store: widget.marketplaceStore,
                        messagingStore: widget.messagingStore,
                        reportStore: widget.reportStore,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: messages.isEmpty
                    ? _EmptyMessages(name: conversation.participant.displayName)
                    : ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
                        itemCount: messages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 18),
                        itemBuilder: (_, index) => _MessageBubble(
                          message: messages[index],
                          isMine:
                              messages[index].senderId ==
                              widget.messagingStore.currentUserId,
                        ),
                      ),
              ),
              if (!conversation.isBlocked)
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    scrollDirection: Axis.horizontal,
                    itemCount: _quickReplies.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, index) => ActionChip(
                      label: Text(_quickReplies[index]),
                      onPressed: () => _send(_quickReplies[index]),
                    ),
                  ),
                ),
              _MessageComposer(
                controller: _messageController,
                blocked: conversation.isBlocked,
                onSend: _send,
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _ConversationHeader extends StatelessWidget {
  const _ConversationHeader({
    required this.conversation,
    required this.onBack,
    required this.onMore,
  });

  final Conversation conversation;
  final VoidCallback onBack;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 10, 10),
    child: Row(
      children: [
        IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                conversation.participant.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 2),
              Text(
                conversation.isBlocked
                    ? 'Đã chặn'
                    : conversation.participant.verified
                    ? 'Đã xác minh · đang hoạt động'
                    : 'Đang hoạt động',
                style: TextStyle(
                  fontSize: 11,
                  color: conversation.isBlocked
                      ? AppColors.red
                      : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onMore,
          icon: const Icon(Icons.more_horiz_rounded),
        ),
      ],
    ),
  );
}

class _ListingContextCard extends StatelessWidget {
  const _ListingContextCard({required this.listing, required this.onTap});

  final Listing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.fromLTRB(22, 0, 22, 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ProductPhoto(
            imageUrl: listing.imageUrls.first,
            width: 54,
            height: 54,
            borderRadius: 13,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 5),
                Text(
                  '${listing.formattedPrice} · Xem tin đăng',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.blue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.blue),
        ],
      ),
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});

  final ChatMessage message;
  final bool isMine;

  String get _time =>
      '${message.sentAt.hour.toString().padLeft(2, '0')}:${message.sentAt.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (message.kind == MessageKind.meetupSuggestion) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 270),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.greenSoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Icon(Icons.map_outlined, color: AppColors.green),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Đề xuất điểm gặp an toàn',
                      style: TextStyle(
                        color: AppColors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      message.text,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 285),
        padding: const EdgeInsets.fromLTRB(15, 12, 15, 9),
        decoration: BoxDecoration(
          color: isMine ? AppColors.blue : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: isMine ? Colors.white : AppColors.text,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              isMine ? '$_time ✓✓' : _time,
              style: TextStyle(
                fontSize: 9,
                color: isMine ? Colors.white70 : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMessages extends StatelessWidget {
  const _EmptyMessages({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        'Bắt đầu trao đổi với $name về món đồ này.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted),
      ),
    ),
  );
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.blocked,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool blocked;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: SafeArea(
      top: false,
      child: blocked
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Bạn đã chặn người dùng này',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.red,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : Row(
              children: [
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.add_rounded, color: AppColors.blue),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    decoration: const InputDecoration(
                      hintText: 'Nhập tin nhắn...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: onSend,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
    ),
  );
}
