import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reloop_campus/core/theme/appearance.dart';

import 'package:reloop_campus/core/widgets/loading_surface.dart';
import 'package:reloop_campus/features/account/data/account_documents.dart';
import 'package:reloop_campus/features/home/presentation/home_screen.dart';
import 'package:reloop_campus/features/profile/presentation/profile_screen.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/presentation/item_detail_screen.dart';
import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';

import 'package:reloop_campus/app/app.dart';
import 'package:reloop_campus/features/auth/presentation/login_screen.dart';
import 'package:reloop_campus/features/auth/presentation/email_account_screen.dart';
import 'package:reloop_campus/features/marketplace/presentation/saved_listings_screen.dart';
import 'package:reloop_campus/features/marketplace/presentation/seller_profile_screen.dart';
import 'package:reloop_campus/features/search/presentation/search_screen.dart';
import 'package:reloop_campus/features/listing/presentation/my_listings_screen.dart';
import 'package:reloop_campus/features/listing/presentation/create_listing_screen.dart';
import 'package:reloop_campus/features/messaging/presentation/conversation_list_screen.dart';
import 'package:reloop_campus/features/safety/presentation/report_screen.dart';
import 'package:reloop_campus/features/safety/domain/report_models.dart';

class _Delayed implements AccountDocuments {
  final gate = Completer<void>();
  final writes = <bool>[];
  @override
  Future<void> write(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    if (!gate.isCompleted) {
      await gate.future;
    }
    writes.add(true);
  }

  @override
  Future<void> delete(String collection, String id) async {
    writes.add(false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MarketplaceStore market([AccountDocuments? docs]) => MarketplaceStore(
  MockListingRepository(),
  seller: () => MockListingRepository.linh,
  documents: docs,
);
void main() {
  testWidgets('Spotlight advances, swipes, pauses and opens current product', (
    t,
  ) async {
    final store = market();
    final items = store.homePage;
    Widget page(bool reduced) => MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: Scaffold(
            body: HomeScreen(
              store: store,
              messagingStore: MessagingStore.empty('a'),
              reportStore: ReportStore(),
              onSearchTap: (_) {},
            ),
          ),
        ),
      ),
    );
    Finder hero(int index) => find
        .byWidgetPredicate(
          (w) => w is Hero && w.tag == 'spotlight-${items[index].id}',
        )
        .hitTestable();
    await t.pumpWidget(page(false));
    await t.pumpAndSettle();
    expect(hero(0), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(hero(1), findsOneWidget);
    await t.pumpWidget(page(true));
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    expect(hero(1), findsOneWidget);
    await t.drag(hero(1), const Offset(-120, 0));
    await t.pumpAndSettle();
    expect(hero(2), findsOneWidget);
    await t.tap(hero(2));
    await t.pumpAndSettle();
    expect(
      t.widget<ItemDetailScreen>(find.byType(ItemDetailScreen)).listing.id,
      items[2].id,
    );
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Appearance.current.value = ThemeMode.system;
  });
  testWidgets('Dark theme across feature screens on a compact phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    Appearance.current.value = ThemeMode.dark;
    addTearDown(() => Appearance.current.value = ThemeMode.system);
    final store = market();
    final chat = MessagingStore.empty('viewer');
    final reports = ReportStore();
    for (final page in <Widget>[
      const LoginScreen(),
      for (final action in EmailAction.values)
        EmailAccountScreen(action: action),
      SearchScreen(store: store, messagingStore: chat, reportStore: reports),
      SavedListingsScreen(
        store: store,
        messagingStore: chat,
        reportStore: reports,
      ),
      SellerProfileScreen(store: store, seller: MockListingRepository.linh),
      MyListingsScreen(store: store),
      CreateListingScreen(store: store),
      ConversationListScreen(
        marketplaceStore: store,
        messagingStore: chat,
        reportStore: reports,
      ),
      ReportScreen(
        store: reports,
        targetType: ReportTargetType.listing,
        targetId: 'lamp-led',
        targetLabel: 'Đèn bàn LED',
      ),
    ]) {
      tester.view.viewInsets = FakeViewPadding(
        bottom:
            page is EmailAccountScreen ||
                page is SearchScreen ||
                page is ReportScreen
            ? 280
            : 0,
      );
      await tester.pumpWidget(
        ReLoopCampusApp(
          key: UniqueKey(),
          home: Scaffold(body: page),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byWidget(page))).brightness,
        Brightness.dark,
      );
      expect(
        tester.takeException(),
        isNull,
        reason: page.runtimeType.toString(),
      );
    }
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  test('Restore all theme preferences after a fresh load', () async {
    for (final mode in ThemeMode.values) {
      expect(await Appearance.current.select(mode), isTrue);
      final restored = Appearance();
      await restored.restore();
      expect(restored.value, mode);
    }
  });
  test('Last tap wins during slow writes without duplicate saves', () async {
    for (final count in [2, 3, 10, 11]) {
      final docs = _Delayed(), store = market(docs);
      final taps = List.generate(count, (_) => store.toggleSaved('lamp-led'));
      expect(store.isSaved('lamp-led'), count.isOdd);
      docs.gate.complete();
      expect(await Future.wait(taps), everyElement(true));
      expect(docs.writes, count.isOdd ? [true] : [true, false]);
      store.dispose();
    }
  });
  test('A newer unsave is sent even if the original write times out', () async {
    final docs = _Delayed(), store = market(docs);
    final first = store.toggleSaved('lamp-led');
    final last = store.toggleSaved('lamp-led');
    docs.gate.completeError(TimeoutException('slow'));
    expect(await first, isTrue);
    expect(await last, isTrue);
    expect(docs.writes, [false]);
    expect(store.isSaved('lamp-led'), isFalse);
    store.dispose();
  });
  test('Failed save rolls back and can be retried', () async {
    final docs = _Delayed(), store = market(docs);
    final save = store.toggleSaved('lamp-led');
    docs.gate.completeError(StateError('offline'));
    expect(await save, isFalse);
    expect(store.isSaved('lamp-led'), isFalse);
    expect(await store.toggleSaved('lamp-led'), isTrue);
    expect(docs.writes, [true]);
    store.dispose();
  });
  testWidgets(
    'Dark Home opens matching spotlight Hero and saves on a small screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final store = market();
      Appearance.current.value = ThemeMode.dark;
      await tester.pumpWidget(
        ReLoopCampusApp(
          home: Scaffold(
            body: HomeScreen(
              store: store,
              messagingStore: MessagingStore.empty('a'),
              reportStore: ReportStore(),
              onSearchTap: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Khám phá'))).brightness,
        Brightness.dark,
      );
      await tester.tap(find.text('Đồ hay quanh bạn.'));
      await tester.pumpAndSettle();
      expect(find.byType(ItemDetailScreen), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is Hero && w.tag == 'spotlight-lamp-led',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Lưu món đồ'));
      await tester.pumpAndSettle();
      expect(store.isSaved('lamp-led'), isTrue);
      expect(find.byTooltip('Bỏ lưu'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Profile settings switch theme with keyboard and reduced motion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ReLoopCampusApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: Scaffold(
                body: ProfileScreen(
                  store: market(),
                  messagingStore: MessagingStore.empty('a'),
                  reportStore: ReportStore(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Cài đặt giao diện'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tối'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Giao diện'))).brightness,
        Brightness.dark,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 270);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('System brightness and static loading, empty and error states', (
    tester,
  ) async {
    final store = MarketplaceStore(
      null,
      seller: () => MockListingRepository.linh,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    store.loading = true;
    await tester.pumpWidget(
      ReLoopCampusApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: Scaffold(
              body: HomeScreen(
                store: store,
                messagingStore: MessagingStore.empty('a'),
                reportStore: ReportStore(),
                onSearchTap: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoadingSurface), findsNWidgets(3));
    expect(
      Theme.of(tester.element(find.text('Khám phá'))).brightness,
      Brightness.dark,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    store.loading = false;
    store.setQuery('test');
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Khám phá'))).brightness,
      Brightness.light,
    );
    expect(find.textContaining('Chưa có tin công khai'), findsOneWidget);
    store.feedFailed = true;
    store.setQuery('');
    await tester.pumpAndSettle();
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.textContaining('Chưa tải được bảng tin'), findsOneWidget);
  });
}
