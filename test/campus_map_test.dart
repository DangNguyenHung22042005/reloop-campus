import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/campus/campus_point.dart';
import 'package:reloop_campus/features/campus/campus_map.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/domain/marketplace_models.dart';
import 'package:reloop_campus/features/marketplace/presentation/item_detail_screen.dart';
import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';
import 'package:reloop_campus/features/search/presentation/search_screen.dart';

Future<void> tapPoint(WidgetTester tester, CampusPoint p) async {
  final pin = find.byWidgetPredicate(
    (w) => w is Tooltip && (w.message ?? '').contains(p.label),
  );
  await tester.tap(pin);
  await tester.pumpAndSettle();
  if (find.text('Chọn điểm VKU').evaluate().isNotEmpty) {
    final target = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(p.label),
    );
    expect(target, findsOneWidget, reason: 'Expected ${p.label} in group');
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }
}

void main() {
  test('Unique campus identifiers, separate A buildings and legacy names', () {
    expect(CampusPoint.values.map((p) => p.id).toSet(), hasLength(8));
    expect(CampusPoint.a.position, isNot(CampusPoint.v.position));
    expect(
      CampusPoint.decode(CampusPoint.c.data, 'Khu C · VKU'),
      CampusPoint.c,
    );
    expect(
      CampusPoint.decode(CampusPoint.e.data, 'Khu E · VKU'),
      CampusPoint.e,
    );
    expect(CampusPoint.named('Sảnh ký túc xá A'), isNull);
  });
  test('Only public landmarks round-trip and directions omit origin', () {
    for (final p in CampusPoint.values) {
      expect(CampusPoint.decode(p.data, p.label), p);
      expect(CampusPoint.decode({...p.data, 'latE6': 0}, p.label), isNull);
      expect(CampusPoint.decode(p.data, 'Thư viện'), isNull);
      expect(
        p.directions.queryParameters.keys,
        unorderedEquals(['destination', 'api', 'travelmode']),
      );
      expect(
        p.directions.queryParameters['destination'],
        '${p.position.latitude},${p.position.longitude}',
      );
    }
    expect(CampusPoint.decode(null, 'Thư viện'), isNull);
  });
  testWidgets(
    'All eight landmarks can be picked at overview zoom on a narrow screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 680);
      addTearDown(tester.view.reset);
      CampusPoint? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: CampusMap(
                tiles: false,
                points: {for (final p in CampusPoint.values) p: 1},
                selected: null,
                onSelect: (p) => picked = p,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final p in CampusPoint.values) {
        await tapPoint(tester, p);
        expect(picked, p);
      }
    },
  );
  testWidgets('GPS denial leaves manual point selection available', (
    tester,
  ) async {
    CampusPoint? picked;
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampusMap(
            tiles: false,
            points: {for (final p in CampusPoint.values) p: 0},
            selected: null,
            onSelect: (p) => picked = p,
            locate: (_) async {
              calls++;
              return null;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.text('Tìm điểm gần tôi'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.textContaining('Không có vị trí'), findsOneWidget);
    await tapPoint(tester, CampusPoint.e);
    await tester.pumpAndSettle();
    expect(picked, CampusPoint.e);
  });
  testWidgets(
    'Filtered map opens listing and retains query, filters and sort on return',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 700);
      addTearDown(tester.view.reset);
      final s = MarketplaceStore(
        MockListingRepository(),
        seller: () => MockListingRepository.linh,
      );
      addTearDown(s.dispose);
      final chair = s.listingById('ergonomic-chair')!;
      await s.updateListing(chair.copyWith(location: CampusPoint.e.label));
      s
        ..setCategory(chair.category)
        ..setMode(chair.exchangeModes.first)
        ..setQuery('ghe')
        ..setSort(ListingSort.priceLowToHigh);
      expect(s.filteredListings.single.point, CampusPoint.e);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: SearchScreen(
              store: s,
              messagingStore: MessagingStore.empty('viewer'),
              reportStore: ReportStore(),
              mapTiles: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byTooltip('Bản đồ'));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(12, 550), const Offset(0, -180));
      await tester.pumpAndSettle();
      await tapPoint(tester, CampusPoint.e);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(chair.title),
        ),
      );
      expect(find.byType(ItemDetailScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Danh sách'));
      await tester.pumpAndSettle();
      expect(s.query, 'ghe');
      expect(s.selectedCategory, chair.category);
      expect(s.mode, chair.exchangeModes.first);
      expect(s.sort, ListingSort.priceLowToHigh);
      expect(find.text(chair.title), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
