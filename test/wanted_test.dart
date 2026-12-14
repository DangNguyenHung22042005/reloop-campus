import 'package:reloop_campus/features/messaging/application/messaging_store.dart';
import 'package:reloop_campus/features/safety/application/report_store.dart';
import 'package:reloop_campus/features/marketplace/presentation/item_detail_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/features/campus/campus_point.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/domain/marketplace_models.dart';
import 'package:reloop_campus/features/wanted/wanted.dart';
import 'package:reloop_campus/features/wanted/wanted_screens.dart';

class _Repo implements WantedStore {
  RowData? saved;
  @override
  Future<void> save(String id, Want? old, RowData fields) async {
    saved = fields;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final lamp = MockListingRepository().getAllListings().firstWhere(
    (l) => l.id == 'lamp-led',
  );
  Want need([RowData extra = const {}]) => Want('request', {
    'title': 'Cần mua den ban',
    'owner': 'buyer',
    'details': '',
    'mode': 'sell',
    'category': 'Nội thất',
    'point': CampusPoint.a.data,
    'place': CampusPoint.a.label,
    'budget': 100000,
    'rev': 1,
    'status': 'open',
    'expires': Timestamp.fromDate(DateTime.now().add(const Duration(days: 1))),
    ...extra,
  });
  test('Vietnamese matching, manual introduction and budget', () {
    expect(need().matches(lamp), isTrue);
    expect(need({'title': 'Bàn gỗ'}).matches(lamp), isFalse);
    expect(need({'title': 'Bàn gỗ'}).accepts(lamp), isTrue);
    for (final data in [
      {'budget': 99999},
      {'category': 'Sách'},
      {'owner': lamp.seller.id},
      {'mode': 'swap'},
      {'status': 'closed'},
      {'status': 'found'},
      {'expires': Timestamp.now()},
    ]) {
      expect(need(data).accepts(lamp), isFalse);
    }
    expect(
      need().accepts(lamp.copyWith(status: ListingStatus.hidden)),
      isFalse,
    );
    for (final mode in ExchangeMode.values.skip(1)) {
      expect(
        need({'mode': mode.name, 'budget': 0})
            .matches(lamp.copyWith(exchangeModes: [mode], clearPrice: true)),
        isTrue,
      );
    }
  });
  test('Suggestions are scoped by request revision and seller', () {
    final row = {
      'want': 'request',
      'rev': 1,
      'seller': lamp.seller.id,
      'listing': lamp.id,
    };
    expect(
      proposed(need(), [
        row,
        row,
        {...row, 'want': 'other'},
        {...row, 'rev': 2},
      ]),
      {itemKey(lamp)},
    );
    expect(proposed(need({'rev': 2}), [row]), isEmpty);
  });
  testWidgets(
    'Edit on small screen with keyboard, changing mode clears budget',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _Repo();
      await tester.pumpWidget(MaterialApp(home: WantedForm(repo, old: need())));
      await tester.tap(find.text('Xin'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(bottom: 240);
      await tester.enterText(find.byType(TextFormField).first, 'Sách cũ');
      await tester.pumpAndSettle();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Lưu nhu cầu'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu nhu cầu'));
      await tester.pumpAndSettle();
      expect(repo.saved?['title'], 'Sách cũ');
      expect(repo.saved?['budget'], 0);
      expect(repo.saved?['mode'], 'giveAway');
    },
  );
  testWidgets(
    'Tap suggested image opens the same product with chat and reporting',
    (t) async {
      final market = MarketplaceStore(
        MockListingRepository(),
        seller: () => MockListingRepository.linh,
      );
      final actions = (
        chat: MessagingStore.empty("me"),
        reports: ReportStore(),
      );
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: WantedPhoto(lamp, market, actions))),
      );
      await t.tap(find.byType(WantedPhoto));
      await t.pumpAndSettle();
      final page = t.widget<ItemDetailScreen>(find.byType(ItemDetailScreen));
      expect(page.listing.id, lamp.id);
      expect(page.messagingStore, same(actions.chat));
      expect(page.reportStore, same(actions.reports));
    },
  );
  testWidgets('Small screen wanted entry', (tester) async {
    final market = MarketplaceStore(
      MockListingRepository(),
      seller: () => MockListingRepository.linh,
    );
    addTearDown(market.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 288,
            child: WantedEntry(
              market,
              actions: (
                chat: MessagingStore.empty("me"),
                reports: ReportStore(),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Tin cần tìm'), findsOneWidget);
  });
}
