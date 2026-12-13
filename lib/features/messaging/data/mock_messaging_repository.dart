import '../../marketplace/data/mock_listing_repository.dart';
import '../../marketplace/domain/marketplace_models.dart';
import '../domain/messaging_models.dart';
import '../domain/messaging_repository.dart';

class MockMessagingRepository implements MessagingRepository {
  MockMessagingRepository({required this.viewerUid});

  final String viewerUid;
  static const _tuan = Seller(
    id: 'seller-tuan',
    displayName: 'Tuấn Anh',
    initials: 'TA',
    university: 'Đại học ABC',
    memberSince: 2025,
    rating: 4.7,
    transactionCount: 11,
    responseRate: 93,
    verified: true,
  );

  static const _ha = Seller(
    id: 'seller-ha',
    displayName: 'Hà Nguyên',
    initials: 'HN',
    university: 'Đại học ABC',
    memberSince: 2026,
    rating: 4.8,
    transactionCount: 8,
    responseRate: 95,
    verified: true,
  );

  static const _minh = Seller(
    id: 'seller-minh',
    displayName: 'Minh Long',
    initials: 'ML',
    university: 'Đại học ABC',
    memberSince: 2024,
    rating: 4.9,
    transactionCount: 27,
    responseRate: 97,
    verified: true,
  );

  @override
  List<Conversation> getConversations() => [
    Conversation(
      id: 'conversation-maya-lamp',
      listingId: 'lamp-led',
      participant: MockListingRepository.maya,
      lastMessage: 'Mình gặp ở thư viện nhé?',
      lastMessageAt: DateTime(2026, 11, 4, 21, 38),
      unreadCount: 2,
    ),
    Conversation(
      id: 'conversation-tuan-books',
      listingId: 'ux-books',
      participant: _tuan,
      lastMessage: 'Cảm ơn bạn nhiều!',
      lastMessageAt: DateTime(2026, 11, 4, 20, 42),
    ),
    Conversation(
      id: 'conversation-ha-chair',
      listingId: 'ergonomic-chair',
      participant: _ha,
      lastMessage: 'Bạn muốn đổi món gì?',
      lastMessageAt: DateTime(2026, 11, 3, 18, 15),
    ),
    Conversation(
      id: 'conversation-minh-bike',
      listingId: 'mini-bike',
      participant: _minh,
      lastMessage: 'Mình đã gửi đề nghị.',
      lastMessageAt: DateTime(2026, 11, 2, 16, 30),
    ),
  ];

  @override
  Map<String, List<ChatMessage>> getMessages() => {
    'conversation-maya-lamp': [
      ChatMessage(
        id: 'message-1',
        conversationId: 'conversation-maya-lamp',
        senderId: 'seller-maya',
        text: 'Chào bạn, đèn này còn không?',
        sentAt: DateTime(2026, 11, 4, 10, 24),
      ),
      ChatMessage(
        id: 'message-2',
        conversationId: 'conversation-maya-lamp',
        senderId: viewerUid,
        text: 'Còn bạn nhé! Bạn muốn gặp ở đâu trong trường?',
        sentAt: DateTime(2026, 11, 4, 10, 26),
      ),
      ChatMessage(
        id: 'message-3',
        conversationId: 'conversation-maya-lamp',
        senderId: 'seller-maya',
        text: 'Mai 10 giờ ở thư viện được không?',
        sentAt: DateTime(2026, 11, 4, 10, 27),
      ),
      ChatMessage(
        id: 'message-4',
        conversationId: 'conversation-maya-lamp',
        senderId: 'system',
        text: 'Thư viện trung tâm · 10:00',
        sentAt: DateTime(2026, 11, 4, 10, 28),
        kind: MessageKind.meetupSuggestion,
      ),
    ],
    'conversation-tuan-books': [
      ChatMessage(
        id: 'message-5',
        conversationId: 'conversation-tuan-books',
        senderId: 'seller-tuan',
        text: 'Bộ sách vẫn còn đủ bốn cuốn chứ bạn?',
        sentAt: DateTime(2026, 11, 4, 20, 30),
      ),
      ChatMessage(
        id: 'message-6',
        conversationId: 'conversation-tuan-books',
        senderId: viewerUid,
        text: 'Đủ bạn nhé, mình đã kiểm tra lại rồi.',
        sentAt: DateTime(2026, 11, 4, 20, 40),
      ),
    ],
    'conversation-ha-chair': [],
    'conversation-minh-bike': [],
  };
}
