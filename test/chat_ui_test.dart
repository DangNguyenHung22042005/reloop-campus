import 'package:reloop_campus/features/marketplace/presentation/seller_profile_screen.dart';
import 'package:reloop_campus/core/widgets/v2_components.dart';
import 'package:reloop_campus/features/messaging/application/cloud_messaging_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/messaging/data/mock_messaging_repository.dart';
import 'package:reloop_campus/features/messaging/domain/messaging_models.dart';
import 'package:reloop_campus/features/messaging/presentation/conversation_screen.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';

import 'package:reloop_campus/features/shell/main_shell.dart';

class _Chat extends MessagingStore {
  _Chat()
    : super(MockMessagingRepository(viewerUid: 'me'), currentUserId: 'me');
  bool retried = false;
  bool requested = false;
  @override
  bool more(String id) => !requested;
  @override
  void older(String id) {
    requested = true;
    notifyListeners();
  }

  @override
  void retry(ChatMessage message) {
    retried = true;
    notifyListeners();
  }

  @override
  List<ChatMessage> messagesFor(String conversationId) => [
    ChatMessage(
      id: 'pending',
      conversationId: conversationId,
      senderId: 'me',
      text: 'Gặp tại thư viện nhé',
      sentAt: DateTime(2026),
      status: retried ? MessageStatus.sent : MessageStatus.failed,
    ),
  ];
}

class _Advanced extends _Chat implements CloudMessagingStore {
  @override
  bool sendMessage(
    String conversationId,
    String text, {
    Map<String, dynamic> extra = const {},
    dynamic image,
  }) => true;
  @override
  bool publishedRoom(String id) => false;
  @override
  String? ownReaction(ChatMessage m) => null;
  String? chosen;
  @override
  Future<void> change(ChatMessage m, {String? reaction, bool? pinned}) async {
    chosen = reaction;
  }

  @override
  List<ChatMessage> messagesFor(String id) => [
    ChatMessage(
      id: 'mid',
      conversationId: id,
      senderId: 'me',
      text: 'Tin nhắn thử',
      sentAt: DateTime(2026),
      status: MessageStatus.sent,
      extra: const {'pinned': true, 'buyerReact': '👍'},
    ),
  ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  testWidgets('Failed avatar uses initial instead of product placeholder', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: V2Avatar(label: 'Maya', imageUrl: 'assets/nonexistent.webp'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('M'), findsOneWidget);
  });
  testWidgets('Both chat header avatar and name open peer profile', (t) async {
    final market = MarketplaceStore(
      MockListingRepository(),
      seller: () => MockListingRepository.linh,
    );
    await t.pumpWidget(
      MaterialApp(
        home: ConversationScreen(
          conversationId: 'conversation-maya-lamp',
          messagingStore: _Chat(),
          marketplaceStore: market,
          reportStore: ReportStore(),
        ),
      ),
    );
    await t.pumpAndSettle();
    for (final target in [
      find.byType(V2Avatar).first,
      find.text('Maya Chen').first,
    ]) {
      await t.tap(target);
      await t.pumpAndSettle();
      expect(
        t
            .widget<SellerProfileScreen>(find.byType(SellerProfileScreen))
            .seller
            .id,
        MockListingRepository.maya.id,
      );
      Navigator.pop(t.element(find.byType(SellerProfileScreen)));
      await t.pumpAndSettle();
    }
  });
  test('Tìm chữ có dấu, không dấu và emoji trong chat', () {
    expect(chatTextMatches('Hẹn ở Đà Nẵng', 'hen o da nang'), isTrue);
    expect(chatTextMatches('Hẹn ở Đà Nẵng', 'HẸN'), isTrue);
    expect(chatTextMatches('Hẹn ở Đà Nẵng', '👍'), isFalse);
    expect(chatTextMatches('👍', '👍'), isTrue);
  });
  testWidgets('Chat nâng cao trên màn nhỏ, nhấn giữ và đính kèm', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final chat = _Advanced();
    final market = MarketplaceStore(
      MockListingRepository(),
      seller: () => MockListingRepository.linh,
    );
    final reports = ReportStore();
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: ConversationScreen(
          conversationId: 'conversation-maya-lamp',
          messagingStore: chat,
          marketplaceStore: market,
          reportStore: reports,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('📌 Đã ghim'), findsOneWidget);
    await t.longPress(find.text('Tin nhắn thử'));
    await t.pumpAndSettle();
    expect(find.text('Trả lời'), findsOneWidget);
    expect(find.text('Bỏ ghim'), findsOneWidget);
    await t.tap(find.text('❤️'));
    await t.pumpAndSettle();
    expect(chat.chosen, '❤️');
    await t.tap(find.byIcon(Icons.add_circle_outline));
    await t.pumpAndSettle();
    expect(find.text('Ảnh từ thư viện'), findsOneWidget);
    expect(find.text('Gợi ý điểm gặp VKU'), findsOneWidget);
    expect(find.text('Chia sẻ đề nghị đã có'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    chat.dispose();
    market.dispose();
    reports.dispose();
  });
  testWidgets('chat icon stays centered when the unread badge changes', (
    tester,
  ) async {
    const icon = Icons.chat_bubble_outline_rounded;
    for (final selected in [true, false]) {
      for (final count in [0, 1, 12, 0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 70,
                  child: CampusTab(
                    count: count,
                    icon: icon,
                    label: 'Trò chuyện',
                    selected: selected,
                    create: false,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final pill = find
            .ancestor(of: find.byIcon(icon), matching: find.byType(Container))
            .first;
        expect(tester.getCenter(find.byIcon(icon)), tester.getCenter(pill));
        expect(find.text('$count'), count == 0 ? findsNothing : findsOneWidget);
      }
    }
  });
  const id = 'conversation-maya-lamp';
  test('muting suppresses alerts without clearing unread', () async {
    final chat = _Chat();
    expect(chat.alerts.single.id, id);
    await chat.mute(id);
    expect(chat.alerts, isEmpty);
    expect(chat.totalUnread, 2);
    await chat.mute(id);
    await chat.block(id);
    expect(chat.alerts, isEmpty);
    chat.dispose();
  });
  testWidgets('chat read, retry, history and compact keyboard', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final chat = _Chat();
    final market = MarketplaceStore(
      MockListingRepository(),
      seller: () => MockListingRepository.linh,
    );
    final reports = ReportStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ConversationScreen(
          conversationId: id,
          messagingStore: chat,
          marketplaceStore: market,
          reportStore: reports,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(chat.totalUnread, 0);
    await tester.tap(find.text('Chưa gửi được · Thử lại'));
    await tester.pumpAndSettle();
    expect(chat.retried, isTrue);
    await tester.tap(find.text('Tải tin nhắn trước'));
    await tester.pumpAndSettle();
    expect(chat.requested, isTrue);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.enterText(find.byType(TextField), 'Mình hẹn sáng mai nhé');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    chat.dispose();
    market.dispose();
    reports.dispose();
  });
}
