import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../marketplace/application/marketplace_store.dart';
import '../../safety/application/report_store.dart';
import '../application/messaging_store.dart';
import '../domain/messaging_models.dart';
import 'conversation_screen.dart';

class ConversationListScreen extends StatefulWidget {
  const ConversationListScreen({
    super.key,
    required this.messagingStore,
    required this.marketplaceStore,
    required this.reportStore,
  });

  final MessagingStore messagingStore;
  final MarketplaceStore marketplaceStore;
  final ReportStore reportStore;

  @override
  State<ConversationListScreen> createState() => _ConversationListScreenState();
}

class _ConversationListScreenState extends State<ConversationListScreen> {
  final _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) {
        _searchController.clear();
        widget.messagingStore.setQuery('');
      }
    });
  }

  void _openConversation(Conversation conversation) {
    widget.messagingStore.markRead(conversation.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationScreen(
          conversationId: conversation.id,
          messagingStore: widget.messagingStore,
          marketplaceStore: widget.marketplaceStore,
          reportStore: widget.reportStore,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: AnimatedBuilder(
      animation: widget.messagingStore,
      builder: (_, _) {
        final conversations = widget.messagingStore.conversations;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Trò chuyện',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: _showSearch ? 'Đóng tìm kiếm' : 'Tìm kiếm',
                    onPressed: _toggleSearch,
                    icon: Icon(
                      _showSearch ? Icons.close_rounded : Icons.search_rounded,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _showSearch
                  ? Padding(
                      key: const ValueKey('search'),
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        onChanged: widget.messagingStore.setQuery,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search_rounded),
                          hintText: 'Tìm người dùng hoặc tin nhắn',
                        ),
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('empty')),
            ),
            SizedBox(
              height: 42,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                scrollDirection: Axis.horizontal,
                children: ConversationFilter.values
                    .map(
                      (filter) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: widget.messagingStore.filter == filter,
                          showCheckmark: false,
                          onSelected: (_) =>
                              widget.messagingStore.setFilter(filter),
                          selectedColor: AppColors.blueSoft,
                          side: BorderSide(
                            color: widget.messagingStore.filter == filter
                                ? AppColors.blue
                                : AppColors.line,
                          ),
                          label: Text(switch (filter) {
                            ConversationFilter.all => 'Tất cả',
                            ConversationFilter.unread =>
                              'Chưa đọc (${widget.messagingStore.totalUnread})',
                            ConversationFilter.active => 'Đang giao dịch',
                          }),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: conversations.isEmpty
                  ? const _EmptyConversations()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      itemCount: conversations.length,
                      separatorBuilder: (_, _) => const Padding(
                        padding: EdgeInsets.only(left: 68),
                        child: Divider(height: 1),
                      ),
                      itemBuilder: (_, index) {
                        final conversation = conversations[index];
                        final listing = widget.marketplaceStore.listingById(
                          conversation.listingId,
                        );
                        return _ConversationTile(
                          conversation: conversation,
                          listingTitle:
                              listing?.title ?? 'Tin đăng không còn tồn tại',
                          onTap: () => _openConversation(conversation),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    ),
  );
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.listingTitle,
    required this.onTap,
  });

  final Conversation conversation;
  final String listingTitle;
  final VoidCallback onTap;

  String get _timeLabel {
    final now = DateTime.now();
    final difference = now.difference(conversation.lastMessageAt);
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes.clamp(1, 59)} phút';
    }
    if (difference.inHours < 24) return '${difference.inHours} giờ';
    if (difference.inDays == 1) return 'Hôm qua';
    return '${conversation.lastMessageAt.day}/${conversation.lastMessageAt.month}';
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: conversation.unreadCount > 0
                    ? AppColors.blueSoft
                    : AppColors.greenSoft,
                child: Text(
                  conversation.participant.initials,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: conversation.unreadCount > 0
                        ? AppColors.blue
                        : AppColors.green,
                  ),
                ),
              ),
              if (conversation.isActive)
                const Positioned(
                  right: 1,
                  bottom: 1,
                  child: CircleAvatar(
                    radius: 6,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 4,
                      backgroundColor: AppColors.green,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        conversation.participant.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      _timeLabel,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  listingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    if (conversation.isMuted) ...[
                      const Icon(
                        Icons.notifications_off_outlined,
                        size: 14,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        conversation.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: conversation.unreadCount > 0
                              ? AppColors.text
                              : AppColors.muted,
                          fontWeight: conversation.unreadCount > 0
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (conversation.unreadCount > 0)
                      Container(
                        width: 21,
                        height: 21,
                        margin: const EdgeInsets.only(left: 8),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.blue,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${conversation.unreadCount}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyConversations extends StatelessWidget {
  const _EmptyConversations();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.forum_outlined, size: 58, color: AppColors.muted),
          SizedBox(height: 14),
          Text(
            'Chưa có cuộc trò chuyện phù hợp',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 6),
          Text(
            'Hãy mở một sản phẩm và nhắn tin cho người bán.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}
