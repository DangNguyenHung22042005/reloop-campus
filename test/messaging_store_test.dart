import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/messaging/data/mock_messaging_repository.dart';
import 'package:reloop_campus/features/messaging/domain/messaging_models.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';
import 'package:reloop_campus/features/safety/domain/report_models.dart';

void main() {
  late MessagingStore messagingStore;
  late ReportStore reportStore;
  late MockListingRepository listingRepository;

  setUp(() {
    messagingStore = MessagingStore(
      MockMessagingRepository(viewerUid: MockListingRepository.linh.id),
      currentUserId: MockListingRepository.linh.id,
    );
    reportStore = ReportStore();
    listingRepository = MockListingRepository();
  });

  tearDown(() {
    messagingStore.dispose();
    reportStore.dispose();
  });

  test('conversation filters and read state are shared', () {
    expect(messagingStore.totalUnread, 2);

    messagingStore.setFilter(ConversationFilter.unread);
    expect(messagingStore.conversations, hasLength(1));

    final conversation = messagingStore.conversations.single;
    messagingStore.markRead(conversation.id);

    expect(messagingStore.totalUnread, 0);
    expect(messagingStore.conversations, isEmpty);
  });

  test('opening a listing reuses or creates the correct conversation', () {
    final existingListing = listingRepository.getListingById('ux-books')!;
    final newListing = listingRepository.getListingById('lamp-clip')!;
    final ownListing = listingRepository.getListingById('ergonomic-chair')!;

    final existing = messagingStore.openOrCreateForListing(existingListing);
    final created = messagingStore.openOrCreateForListing(newListing);

    expect(existing, isNotNull);
    expect(created?.listingId, 'lamp-clip');
    expect(messagingStore.openOrCreateForListing(ownListing), isNull);
  });

  test('sending and receiving messages updates conversation preview', () {
    const id = 'conversation-maya-lamp';
    final before = messagingStore.messagesFor(id).length;

    expect(
      messagingStore.sendMessage(id, 'Mình đồng ý gặp ở thư viện.'),
      isTrue,
    );
    messagingStore.receiveDemoReply(id);

    expect(messagingStore.messagesFor(id), hasLength(before + 2));
    expect(
      messagingStore.conversationById(id)?.lastMessage,
      contains('Mình đã nhận được'),
    );
  });

  test('blocked conversation rejects new messages and can be deleted', () {
    const id = 'conversation-maya-lamp';

    messagingStore.toggleBlocked(id);

    expect(messagingStore.sendMessage(id, 'Tin nhắn bị chặn'), isFalse);
    expect(messagingStore.deleteConversation(id), isTrue);
    expect(messagingStore.conversationById(id), isNull);
  });

  test('reports are retained in memory with target and attachments', () async {
    await reportStore.submit(
      targetType: ReportTargetType.listing,
      targetId: 'lamp-clip',
      reason: ReportReason.misleading,
      details: 'Thông tin sản phẩm không đúng thực tế.',
      attachmentPaths: const ['photo.jpg'],
    );

    expect(reportStore.reports, hasLength(1));
    expect(reportStore.reports.single.targetId, 'lamp-clip');
    expect(reportStore.reports.single.attachmentPaths, ['photo.jpg']);
  });
}
