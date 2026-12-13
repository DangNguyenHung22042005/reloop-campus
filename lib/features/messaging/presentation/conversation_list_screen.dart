import '../../../core/theme/appearance.dart';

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
      animation: Listenable.merge([
        widget.messagingStore,
        widget.marketplaceStore,
      ]),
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
                      color: context.palette.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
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
                          selectedColor: context.panel(AppColors.blueSoft),
                          labelStyle: TextStyle(
                            color: context.palette.onSurface,
                          ),
                          side: BorderSide(
                            color: widget.messagingStore.filter == filter
                                ? context.palette.primary
                                : context.borderTone,
                          ),
                          label: Text(switch (filter) {
                            ConversationFilter.all => 'Tất cả',
                            ConversationFilter.unread =>
                              'Chưa đọc (${widget.messagingStore.totalUnread})',
                            ConversationFilter.active => 'Chưa chặn',
                          }),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 4),
            if (widget.messagingStore.error != null)
              TextButton(
                onPressed: widget.messagingStore.reconnect,
                child: Text('${widget.messagingStore.error} Thử lại'),
              ),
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
                              listing?.title ??
                              'Tin chưa tải hoặc không còn hiển thị',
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
                    ? context.panel(AppColors.blueSoft)
                    : context.panel(AppColors.greenSoft),
                child: Text(
                  conversation.participant.initials,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: conversation.unreadCount > 0
                        ? context.palette.primary
                        : context.positive,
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
                      style: TextStyle(
                        fontSize: 10,
                        color: context.palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  listingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.palette.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    if (conversation.isMuted) ...[
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 14,
                        color: context.palette.onSurfaceVariant,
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
                              ? context.palette.onSurface
                              : context.palette.onSurfaceVariant,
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
                          conversation.unreadCount > 99
                              ? '99+'
                              : '${conversation.unreadCount}',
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
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.forum_outlined,
            size: 58,
            color: context.palette.onSurfaceVariant,
          ),
          SizedBox(height: 14),
          Text(
            'Chưa có cuộc trò chuyện phù hợp',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 6),
          Text(
            'Hãy mở một sản phẩm và nhắn tin cho người bán.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: context.palette.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}
