import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/account/data/account_documents.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/domain/listing_search.dart';
import 'package:reloop_campus/features/marketplace/domain/marketplace_models.dart';
import 'package:reloop_campus/features/marketplace/presentation/item_detail_screen.dart';
import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/messaging/data/mock_messaging_repository.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';
import 'package:reloop_campus/features/search/presentation/search_screen.dart';

class _Cloud implements AccountDocuments {
  final stream = StreamController<void>.broadcast();
  final favorites = <String>[];
  final limits = <int>[];
  bool hidden = false;
  @override
  Stream<List<Map<String, dynamic>>> watchPublished(int limit) async* {
    limits.add(limit);
    List<Map<String, dynamic>> page() => List.generate(
      28,
      (i) => <String, dynamic>{
        'id': 'item-$i',
        'ownerId': 'alice',
        'title': i == 27 ? 'Đèn bàn LED' : 'Sách $i',
        'published': true,
        if (i == 0) 'cardColor': '#DCD1F5',
        'status': 'active',
        'category': i == 27 ? 'Nội thất' : 'Sách',
        'price': (i + 1) * 1000,
        'createdAt': 100000 - i,
        'description': 'Còn sử dụng tốt',
        'location': 'Thư viện',
        'distanceKm': 0.2,
        'exchangeModes': ['sell'],
        'condition': 'good',
        'conditionLabel': 'Tốt',
        'imageUrls': ['assets/v2/lamp.webp'],
        'conditionDetail': {
          'functionality': '',
          'appearance': '',
          'accessories': '',
          'cleanliness': '',
          'score': 4,
        },
      },
    ).where((e) => !hidden || e['id'] != 'item-27').take(limit).toList();
    yield page();
    await for (final _ in stream.stream) {
      yield page();
    }
  }

  @override
  Future<Map<String, dynamic>> publicSeller(String uid) async => {
    'displayName': 'Alice',
  };
  @override
  Future<List<Map<String, dynamic>>> read(String collection) async => [];
  @override
  Future<List<String>> savedIds() async => favorites.toList();
  @override
  Future<void> write(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    favorites.insert(0, id);
  }

  @override
  Future<void> delete(String collection, String id) async {
    favorites.remove(id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'Vietnamese accents, case, punctuation, multiple terms and combining marks',
    () {
      expect(normalizeSearch('  ĐÈN---BÀN,   Đỏ!  '), 'den ban do');
      expect(normalizeSearch('Đe\u0300n ba\u0300n'), 'den ban');
      expect(normalizeSearch('Đường Trường ĐH'), 'duong truong dh');
    },
  );
  testWidgets(
    'older listing, UID favorites after rebuilding the store, hide and restore',
    (tester) async {
      final cloud = _Cloud();
      MarketplaceStore open() => MarketplaceStore(
        null,
        documents: cloud,
        seller: () => MockListingRepository.linh,
      );
      var store = open();
      await store.sync();
      await tester.pumpAndSettle();
      expect(store.listings, hasLength(12));
      expect(
        store.listings.firstWhere((item) => item.id == 'item-0').cardColor,
        '#DCD1F5',
      );
      expect(store.more, isTrue);
      store.loadMore();
      await tester.pumpAndSettle();
      expect(store.listings, hasLength(24));
      store.setQuery('LED ban DEN');
      store.setCategory('Nội thất');
      store.setMode(ExchangeMode.sell);
      await tester.pumpAndSettle();
      expect(store.filteredListings.single.id, 'item-27');
      expect(store.listingsBySeller('alice').length, 28);
      expect(await store.toggleSaved('item-27'), isTrue);
      store.dispose();
      store = open();
      await store.sync();
      store.requireCatalog();
      await tester.pumpAndSettle();
      expect(store.savedListings.single.title, 'Đèn bàn LED');
      cloud.hidden = true;
      cloud.stream.add(null);
      await tester.pumpAndSettle();
      expect(store.savedListings, isEmpty);
      expect(store.unavailableSavedIds, ['item-27']);
      cloud.hidden = false;
      cloud.stream.add(null);
      await tester.pumpAndSettle();
      expect(store.savedListings.single.id, 'item-27');
      store.setSort(ListingSort.priceHighToLow);
      expect(store.filteredListings.first.price, 28000);
      store.setSort(ListingSort.priceLowToHigh);
      expect(store.filteredListings.first.price, 1000);
      store.setMode(ExchangeMode.borrow);
      expect(store.filteredListings, isEmpty);
      store.resetSearchAndFilters();
      expect(store.filteredListings.length, 28);
      store.dispose();
      await cloud.stream.close();
    },
  );
  testWidgets('search menus and reset on a small screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MarketplaceStore(
      MockListingRepository(),
      seller: () => MockListingRepository.linh,
    );
    final chat = MessagingStore(
      MockMessagingRepository(viewerUid: 'viewer'),
      currentUserId: 'viewer',
    );
    final reports = ReportStore();
    addTearDown(store.dispose);
    addTearDown(chat.dispose);
    addTearDown(reports.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SearchScreen(
            store: store,
            messagingStore: chat,
            reportStore: reports,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'den ban');
    await tester.pumpAndSettle();
    for (final label in ['Danh mục', 'Nội thất', 'Hình thức', 'Tặng']) {
      final target = find.text(label).first;
      if (label == 'Nội thất' || label == 'Tặng') {
        await tester.tapAt(tester.getCenter(target));
      } else {
        await tester.tap(target);
      }
      await tester.pumpAndSettle();
    }
    expect(store.selectedCategory, 'Nội thất');
    expect(store.mode, ExchangeMode.giveAway);
    expect(store.filteredListings, isEmpty);
    await tester.tap(find.text('Xóa lọc'));
    await tester.pumpAndSettle();
    expect(store.filteredListings, isNotEmpty);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('gallery opens condition then seller', (tester) async {
    final store = MarketplaceStore(
      MockListingRepository(),
      seller: () => MockListingRepository.linh,
    );
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ItemDetailScreen(
          listing: store.listingById('lamp-led')!,
          store: store,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PageView).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tình trạng'));
    await tester.pumpAndSettle();
    final seller = find.text('Hồ sơ và tin của người bán');
    await tester.scrollUntilVisible(
      seller,
      220,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(seller);
    await tester.pumpAndSettle();
    expect(find.text('Maya Chen'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
