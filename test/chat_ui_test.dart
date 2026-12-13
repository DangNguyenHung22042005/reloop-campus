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

void main() {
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
