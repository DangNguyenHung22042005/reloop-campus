import 'package:flutter/foundation.dart';

import '../../marketplace/domain/marketplace_models.dart';
import '../domain/messaging_models.dart';
import '../domain/messaging_repository.dart';

enum NoticeKind { message, meeting, completed }

typedef InAppNotice = ({NoticeKind kind, String text});

class MessagingStore extends ChangeNotifier {
  MessagingStore(MessagingRepository repository, {required this.currentUserId})
    : _conversations = repository.getConversations().toList(),
      _messages = repository.getMessages().map(
        (key, value) => MapEntry(key, value.toList()),
      );

  MessagingStore.empty(this.currentUserId)
    : _conversations = [],
      _messages = {};

  final String currentUserId;
  String? error;
  bool publishedRoom(String id) => true;
  final notices = ValueNotifier<InAppNotice?>(null);
  @override
  void dispose() {
    notices.dispose();
    super.dispose();
  }

  List<Conversation> get alerts =>
      _conversations
          .where(
            (c) =>
                visible(c) && !c.isMuted && !c.isBlocked && c.unreadCount > 0,
          )
          .toList()
        ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
  bool more(String id) => false;
  void watch(String id) {}
  void leave(String id) {}
  void older(String id) {}
  void retry(ChatMessage message) {}
  void reconnect() {}
  Future<bool> hide(String id) async => deleteConversation(id);
  Future<bool> block(String id) async {
    toggleBlocked(id);
    return true;
  }

  Future<bool> mute(String id) async {
    toggleMuted(id);
    return true;
  }

  bool visible(Conversation c) => true;
  List<Conversation> get rooms => _conversations;

  final List<Conversation> _conversations;
  final Map<String, List<ChatMessage>> _messages;

  String _query = '';
  ConversationFilter _filter = ConversationFilter.all;

  List<Conversation> get blockedConversations =>
      List.unmodifiable(_conversations.where((c) => c.isBlocked));

  String get query => _query;
  ConversationFilter get filter => _filter;
  int get totalUnread => _conversations
      .where(visible)
      .fold(0, (total, conversation) => total + conversation.unreadCount);

  List<Conversation> get conversations {
    final normalized = _query.trim().toLowerCase();
    final result = _conversations.where((conversation) {
      final matchesQuery =
          normalized.isEmpty ||
          conversation.participant.displayName.toLowerCase().contains(
            normalized,
          ) ||
          conversation.lastMessage.toLowerCase().contains(normalized);
      final matchesFilter = switch (_filter) {
        ConversationFilter.all => true,
        ConversationFilter.unread => conversation.unreadCount > 0,
        ConversationFilter.active => !conversation.isBlocked,
      };
      return visible(conversation) && matchesQuery && matchesFilter;
    }).toList();
    result.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    return result;
  }

  Conversation? conversationById(String id) {
    for (final conversation in _conversations) {
      if (conversation.id == id) return conversation;
    }
    return null;
  }

  List<ChatMessage> messagesFor(String conversationId) =>
      List.unmodifiable(_messages[conversationId] ?? const []);

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setFilter(ConversationFilter value) {
    _filter = value;
    notifyListeners();
  }

  Conversation? openOrCreateForListing(Listing listing) {
    if (listing.seller.id == currentUserId) return null;
    for (final conversation in _conversations) {
      if (conversation.listingId == listing.id &&
          conversation.participant.id == listing.seller.id) {
        markRead(conversation.id);
        return conversationById(conversation.id);
      }
    }
    final now = DateTime.now();
    final conversation = Conversation(
      id: 'conversation-${now.microsecondsSinceEpoch}',
      listingId: listing.id,
      participant: listing.seller,
      lastMessage: 'Bắt đầu cuộc trò chuyện về ${listing.title}',
      lastMessageAt: now,
    );
    _conversations.insert(0, conversation);
    _messages[conversation.id] = [];
    notifyListeners();
    return conversation;
  }

  void markRead(String conversationId) {
    _replaceConversation(
      conversationId,
      (conversation) => conversation.copyWith(unreadCount: 0),
    );
  }

  bool sendMessage(String conversationId, String text) {
    final value = text.trim();
    final conversation = conversationById(conversationId);
    if (value.isEmpty || conversation == null || conversation.isBlocked) {
      return false;
    }
    final now = DateTime.now();
    (_messages[conversationId] ??= []).add(
      ChatMessage(
        id: 'message-${now.microsecondsSinceEpoch}',
        conversationId: conversationId,
        senderId: currentUserId,
        text: value,
        sentAt: now,
        status: MessageStatus.read,
      ),
    );
    _replaceConversation(
      conversationId,
      (item) =>
          item.copyWith(lastMessage: value, lastMessageAt: now, unreadCount: 0),
      notify: false,
    );
    notifyListeners();
    return true;
  }

  void receiveDemoReply(String conversationId) {
    final conversation = conversationById(conversationId);
    if (conversation == null || conversation.isBlocked) return;
    final now = DateTime.now();
    const reply = 'Mình đã nhận được tin nhắn, mình phản hồi ngay nhé!';
    (_messages[conversationId] ??= []).add(
      ChatMessage(
        id: 'message-${now.microsecondsSinceEpoch}',
        conversationId: conversationId,
        senderId: conversation.participant.id,
        text: reply,
        sentAt: now,
      ),
    );
    _replaceConversation(
      conversationId,
      (item) => item.copyWith(lastMessage: reply, lastMessageAt: now),
      notify: false,
    );
    notifyListeners();
  }

  void toggleMuted(String conversationId) {
    _replaceConversation(
      conversationId,
      (conversation) => conversation.copyWith(isMuted: !conversation.isMuted),
    );
  }

  void toggleBlocked(String conversationId) {
    _replaceConversation(
      conversationId,
      (conversation) =>
          conversation.copyWith(isBlocked: !conversation.isBlocked),
    );
  }

  bool deleteConversation(String conversationId) {
    final before = _conversations.length;
    _conversations.removeWhere(
      (conversation) => conversation.id == conversationId,
    );
    if (_conversations.length == before) return false;
    _messages.remove(conversationId);
    notifyListeners();
    return true;
  }

  void _replaceConversation(
    String id,
    Conversation Function(Conversation conversation) update, {
    bool notify = true,
  }) {
    final index = _conversations.indexWhere(
      (conversation) => conversation.id == id,
    );
    if (index == -1) return;
    _conversations[index] = update(_conversations[index]);
    if (notify) notifyListeners();
  }
}
