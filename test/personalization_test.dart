import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/home/presentation/home_screen.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/discovery_repository.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/domain/discovery.dart';
import 'package:reloop_campus/features/marketplace/domain/marketplace_models.dart';
import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';

class _Remote implements DiscoveryRepository {
  final stream = StreamController<HistorySnapshot>.broadcast(sync: true);
  final writes = <Activity>[];
  @override
  Stream<HistorySnapshot> watch() => stream.stream;
  @override
  Stream<Map<String, int>> popular() =>
      Stream.value({'lamp-led': 2, 'mini-bike': 6, 'deleted': 100});
  @override
  Future<void> record(Activity event, Timestamp since, {String? seller}) async {
    writes.add(event);
  }

  @override
  Future<void> reset(bool enabled, Timestamp since) async =>
      throw StateError('offline');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final now = DateTime(2026, 12, 14);
  MarketplaceStore create([
    Seller user = MockListingRepository.linh,
    DiscoveryRepository? remote,
  ]) {
    final store = MarketplaceStore(
      MockListingRepository(),
      seller: () => user,
      discovery: remote,
    );
    addTearDown(store.dispose);
    return store;
  }

  test(
    'Separate UID preferences and cold start, Vietnamese search and free items',
    () async {
      final a = create(), b = create(MockListingRepository.maya);
      expect(a.forYou.first.id, 'ergonomic-chair');
      a.setQuery('sach', addToHistory: true);
      await b.toggleSaved('mini-bike');
      expect(a.forYou.first.category, 'Sách');
      expect(b.forYou.first.category, 'Di chuyển');
      expect(b.searchHistory, isEmpty);
      expect(a.freeItems.map((e) => e.id), contains('ux-books'));
      a.recordView(a.listingById('lamp-led')!);
      expect(a.recent.single.id, 'lamp-led');
      expect(b.recent, isEmpty);
    },
  );
  test('Bounded repeats, 14 day half-life and one signal per deal state', () {
    expect(Signal.values.map((e) => e.weight), [1, 2, 3, 5, 8]);
    Activity view(int days) => Activity(
      Signal.view,
      'lamp-led',
      'Nội thất',
      '',
      now.add(Duration(days: days)),
    );
    expect(view(-14).weight(now), .5);
    var history = const Discovery().record(view(0)).record(view(0));
    expect(history.events, hasLength(1));
    for (var day = 1; day < 6; day++) {
      history = history.record(view(day));
    }
    expect(history.events, hasLength(3));
    for (final kind in [Signal.offer, Signal.complete]) {
      final e = Activity(kind, 'deal', 'Sách', '', now);
      history = history.record(e).record(e);
    }
    expect(history.events, hasLength(5));
    expect(
      history
          .rank(MockListingRepository().getAllListings(), now)
          .first
          .category,
      'Sách',
    );
    for (var i = 0; i < 100; i++) {
      history = history.record(Activity(Signal.search, 'q$i', '', '', now));
    }
    expect(history.events, hasLength(80));
  });
  test(
    'Unavailable items vanish from recent, recommendations and similar',
    () async {
      final s = create();
      final chair = s.listingById('ergonomic-chair')!;
      final lamp = s.listingById('lamp-led')!;
      s.recordView(chair);
      expect(s.similar(lamp), contains(chair));
      expect(s.similar(lamp), isNot(contains(lamp)));
      for (final status in [ListingStatus.hidden, ListingStatus.sold]) {
        expect(await s.changeListingStatus(chair.id, status), isTrue);
        expect(s.recent, isEmpty);
        expect(
          [...s.similar(lamp), ...s.forYou].any((i) => i.id == chair.id),
          isFalse,
        );
      }
    },
  );
  test(
    'Clearing and opting out leave saves intact and stop all signals',
    () async {
      final s = create();
      final book = s.listingById('ux-books')!;
      await s.toggleSaved(book.id);
      s.recordView(book);
      await s.resetDiscovery(true);
      expect(s.recent, isEmpty);
      expect(s.isSaved(book.id), isTrue);
      await s.resetDiscovery(false);
      s.recordView(book);
      s.setQuery('sách', addToHistory: true);
      await s.toggleSaved('lamp-led');
      s.recordDeal(
        id: 'd',
        listing: book.id,
        title: book.title,
        at: now,
        complete: true,
      );
      expect(s.searchHistory, isEmpty);
      expect(s.hasInterests, isFalse);
      expect(s.forYou.first.id, 'ergonomic-chair');
      await s.resetDiscovery(true);
      expect(s.hasInterests, isFalse);
    },
  );
  test('No remote writes before consent state, on opt-out or stale deals, retry after error', () async {
    final repo = _Remote();
    final s = create(MockListingRepository.linh, repo)..startDiscovery();
    final book = s.listingById('ux-books')!;
    s.recordView(book);
    void emit(bool enabled) => repo.stream.add((
      history: Discovery(enabled: enabled),
      since: Timestamp.fromDate(now),
    ));
    emit(false);
    s.recordView(book);
    emit(true);
    s.recordDeal(
      id: 'old',
      listing: book.id,
      title: book.title,
      at: now.subtract(const Duration(seconds: 1)),
      complete: true,
    );
    expect(repo.writes, isEmpty);
    s.recordView(book);
    expect(repo.writes.single.kind, Signal.view);
    expect(await s.resetDiscovery(false), isFalse);
    expect(s.discoveryFailed, isTrue);
    expect(s.popular.map((i) => i.id), ['mini-bike', 'lamp-led']);
    emit(false);
    expect(s.discoveryFailed, isFalse);
    await repo.stream.close();
  });
  test(
    'Confirmed offer and completion retain category after withdrawal from feed',
    () async {
      final s = create();
      final chair = s.listingById('ergonomic-chair')!;
      void record(bool complete) => s.recordDeal(
        id: 'deal-chair',
        listing: chair.id,
        title: 'ABC',
        at: DateTime.now(),
        complete: complete,
      );
      record(false);
      await s.deleteListing(chair.id);
      await s.toggleSaved('mini-bike');
      s.setQuery('xe dap', addToHistory: true);
      s.recordView(s.listingById('mini-bike')!);
      expect(s.forYou.first.id, 'mini-bike');
      record(true);
      expect(s.forYou.first.category, 'Nội thất');
      expect(s.forYou, isNot(contains(chair)));
    },
  );
  testWidgets('Compact dark Home, separate Hero tags and confirmed opt-out', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final s = create();
    s.recordView(s.listingById('ux-books')!);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: HomeScreen(
            store: s,
            messagingStore: MessagingStore.empty('a'),
            reportStore: ReportStore(),
            onSearchTap: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Vừa xem'),
      150,
      scrollable: scroll,
    );
    await tester.pumpAndSettle();
    final tags = tester.widgetList<Hero>(find.byType(Hero)).map((h) => h.tag);
    expect(tags.toSet().length, tags.length);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byTooltip('Cá nhân hóa'),
      -140,
      scrollable: scroll,
    );
    await tester.ensureVisible(find.byTooltip('Cá nhân hóa'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cá nhân hóa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gợi ý theo sở thích'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tắt và xóa'));
    await tester.pumpAndSettle();
    expect(s.personalized, isFalse);
    expect(find.text('Tin mới nhất'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
