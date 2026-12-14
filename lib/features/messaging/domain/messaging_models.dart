import '../../marketplace/domain/marketplace_models.dart';

enum MessageStatus { sent, delivered, read, sending, failed }

enum MessageKind { text, meetupSuggestion, system }

enum ConversationFilter { all, unread, active }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.status = MessageStatus.read,
    this.kind = MessageKind.text,
    this.extra = const {},
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final MessageStatus status;
  final MessageKind kind;
  final Map<String, dynamic> extra;
  bool get recalled => extra['recalled'] == true;
  bool get pinned => extra['pinned'] == true;
  String? get reply => extra['reply'];
  bool get photo => extra['photo'] == true;
  static const reactions = ['❤️', '👍', '😂', '😮', '😢', '🙏'];
}

class Conversation {
  const Conversation({
    required this.id,
    required this.listingId,
    required this.participant,
    required this.lastMessage,
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.isMuted = false,
    this.isBlocked = false,
    this.isActive = true,
  });

  final String id;
  final String listingId;
  final Seller participant;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;
  final bool isMuted;
  final bool isBlocked;
  final bool isActive;

  Conversation copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
    bool? isMuted,
    bool? isBlocked,
    bool? isActive,
  }) => Conversation(
    id: id,
    listingId: listingId,
    participant: participant,
    lastMessage: lastMessage ?? this.lastMessage,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    unreadCount: unreadCount ?? this.unreadCount,
    isMuted: isMuted ?? this.isMuted,
    isBlocked: isBlocked ?? this.isBlocked,
    isActive: isActive ?? this.isActive,
  );
}
