import 'package:reloop_campus/features/deals/green.dart';

import 'dart:async';

import 'package:reloop_campus/features/deals/community.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/deals/deal_repository.dart';
import 'package:reloop_campus/features/deals/deal_screens.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';

Deal sample(DealState state, {String mode = 'sell', String actor = 'buyer'}) =>
    Deal('abc', {
      'members': ['buyer', 'seller'],
      'state': state.name,
      'actor': actor,
      'at': Timestamp.now(),
      'title': 'Đèn bàn LED',
      'image': 'assets/v2/lamp.webp',
      'rev': 1,
      'note': '',
      'price': mode == 'sell' ? 100000 : 0,
      'mode': mode,
      'place': '',
      'meeting': null,
      'due': mode == 'borrow' ? Timestamp.fromDate(DateTime(2035)) : null,
    });

class _Community extends Community {
  _Community(super.uid);
  final sent = <Fields>[];
  @override
  Stream<List<Fields>> reviews({required bool sent}) =>
      Stream.value(sent ? this.sent : []);
  @override
  Stream<List<Fields>> scores() => Stream.value([]);
  @override
  Future<void> review(Deal deal, int stars, String note) async {
    sent.add({'deal': deal.id, 'stars': stars, 'note': note});
  }
}

class _Repo implements DealRepository {
  _Repo(this.deal, {this.uid = 'seller'});
  final Deal deal;
  @override
  late final _Community community = _Community(uid);
  DealState? result;
  Fields? changesSent;
  @override
  final String uid;
  @override
  Stream<List<Deal>> inbox() => Stream.value([deal]);
  @override
  Stream<Deal> watch(String id) => Stream.value(deal);
  @override
  Stream<List<Deal>> events(String id) => Stream.value([deal]);
  @override
  Future<Fields?> person(String id) async => {'displayName': 'Linh Nguyễn'};
  @override
  Future<void> act(Deal d, DealState next, [Fields changes = const {}]) async {
    result = next;
    changesSent = changes;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _QrRepo extends _Repo {
  _QrRepo(super.deal, {required super.uid});
  final updates = StreamController<Deal>.broadcast();
  var age = Duration.zero;
  var calls = 0;
  @override
  Stream<Deal> watch(String id) => updates.stream;
  @override
  Future<HandoffTicket> issueQr(Deal d) async =>
      HandoffTicket('a' * 48, DateTime.now().subtract(age));
  @override
  Future<HandoffTicket> checkQr(Deal d, String raw) async {
    if (HandoffTicket.parse(raw) == null) throw const FormatException();
    return issueQr(d);
  }

  @override
  Future<void> act(Deal d, DealState next, [Fields changes = const {}]) async {
    calls++;
    await super.act(d, next, changes);
    updates.add(
      Deal(d.id, {
        ...d.data,
        ...changes,
        'state': next.name,
        'event': 'receipt-1',
      }),
    );
  }
}

class _Board implements GreenBoard {
  String? choice;
  final changes = StreamController<Fields>.broadcast();
  @override
  Stream<Fields> settings() async* {
    yield GreenBoard.empty;
    yield* changes.stream;
  }

  @override
  Stream<List<Fields>> leaders() => Stream.value([
    {'points': 10, 'entry': 'a', 'label': ''},
    {'points': 10, 'entry': 'b', 'label': 'Lá'},
  ]);
  @override
  Future<void> participate(String? label) async {
    choice = label;
    changes.add({
      ...GreenBoard.empty,
      'entry': label == null ? '' : 'a',
      'label': label ?? '',
    });
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test(
    'Điểm lịch sử riêng theo UID, chống lặp, phân tháng và lượt dùng lại',
    () {
      Deal row(String mode, DealState state, int month) => Deal(mode, {
        ...sample(state, mode: mode).data,
        'at': Timestamp.fromDate(DateTime(2026, month, 15)),
      });
      final rows = [
        row('sell', DealState.completed, 1),
        row('swap', DealState.completed, 1),
        row('giveAway', DealState.completed, 2),
        row('borrow', DealState.returned, 2),
        sample(DealState.cancelled),
      ];
      final seller = GreenProgress('seller', [...rows, ...rows.reversed]);
      expect(seller.points, 65);
      expect(seller.monthPoints(DateTime(2026, 2)), 40);
      expect(seller.monthPoints(DateTime(2025, 2)), 0);
      expect(GreenProgress('buyer', rows).points, 25);
      expect(GreenProgress('third', rows).points, 0);
      expect(Impact(rows).items.length, 4);
      for (final state in [
        DealState.borrowed,
        DealState.returning,
        DealState.completed,
      ]) {
        expect(GreenProgress('seller', [row('borrow', state, 1)]).points, 0);
      }
    },
  );
  test('Ngưỡng cấp và tiến độ', () {
    for (final level in GreenProgress.levels.entries) {
      final rows = List.generate(
        level.key ~/ 10,
        (i) => Deal('id$i', sample(DealState.completed).data),
      );
      final score = GreenProgress('buyer', rows);
      expect(score.level, level.value);
      expect(score.progress, level.key == 600 ? 1 : 0);
      if (rows.isNotEmpty) {
        expect(GreenProgress('buyer', rows.skip(1)).next, level.key);
      }
    }
  });
  testWidgets('Ẩn danh, đồng hạng, rút tham gia trên màn nhỏ', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final api = _Board();
    addTearDown(api.changes.close);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GreenRanking(api, _Repo(sample(DealState.completed))),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Bạn chưa tham gia'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Tham gia ẩn danh'), 100);
    await t.tap(find.text('Tham gia ẩn danh'));
    await t.pumpAndSettle();
    expect(api.choice, '');
    expect(find.textContaining('#1  '), findsNWidgets(2));
    await t.scrollUntilVisible(find.text('Rút tham gia'), 100);
    await t.tap(find.text('Rút tham gia'));
    await t.pumpAndSettle();
    expect(api.choice, isNull);
    expect(t.takeException(), isNull);
  });
  testWidgets('Poster và thử thách tháng trên màn nhỏ', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final repo = _Repo(sample(DealState.completed));
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await t.pumpWidget(
        MaterialApp(key: UniqueKey(), theme: theme, home: GreenJourney(repo)),
      );
      await t.pumpAndSettle();
      expect(find.text('10 điểm xanh'), findsOneWidget);
      await Scrollable.ensureVisible(
        t.element(find.text('Chia sẻ hành trình')),
        alignment: 0.4,
      );
      await t.pumpAndSettle();
      expect(find.textContaining('Thử thách tháng'), findsOneWidget);
      await t.tap(find.text('Chia sẻ hành trình'));
      await t.pumpAndSettle();
      expect(find.text('Chia sẻ poster'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });
  test('Opaque versioned QR and expiry boundary', () {
    final ticket = HandoffTicket('a' * 48, DateTime(2026));
    expect(HandoffTicket.parse(ticket.payload), ticket.code);
    for (final bad in [
      ticket.code,
      '${ticket.payload}/',
      ticket.payload.substring(1),
      HandoffTicket.prefix + 'z' * 48,
    ]) {
      expect(HandoffTicket.parse(bad), isNull);
    }
    expect(
      ticket.remaining(ticket.issued.add(const Duration(seconds: 120))),
      0,
    );
  });
  testWidgets('Seller can replace expired QR on a small phone', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final repo = _QrRepo(sample(DealState.handed), uid: 'seller')
      ..age = const Duration(minutes: 3);
    addTearDown(repo.updates.close);
    await t.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: HandoffScreen(repo, repo.deal)),
    );
    await t.pumpAndSettle();
    expect(find.text('Mã đã hết hạn'), findsOneWidget);
    repo.age = Duration.zero;
    await t.tap(find.text('Tạo mã mới'));
    await t.pumpAndSettle();
    expect(find.textContaining('Mã còn hiệu lực'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'Wrong scan, retry, explicit confirmation, double tap and receipt',
    (t) async {
      await t.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final repo = _QrRepo(
        sample(DealState.handed, mode: 'borrow'),
        uid: 'buyer',
      );
      addTearDown(repo.updates.close);
      late ValueChanged<String> scan;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: HandoffScreen(
            repo,
            repo.deal,
            scanner: (callback) {
              scan = callback;
              return const SizedBox();
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      scan('not a ticket');
      await t.pumpAndSettle();
      await t.tap(find.text('Quét lại'));
      await t.pumpAndSettle();
      scan(HandoffTicket.prefix + 'a' * 48);
      await t.pumpAndSettle();
      expect(repo.calls, 0);
      final confirm = find.text('Xác nhận đã nhận món');
      await t.scrollUntilVisible(confirm, 160);
      await t.pumpAndSettle();
      await t.tap(confirm);
      await t.tap(confirm);
      await t.pumpAndSettle();
      expect(repo.calls, 1);
      expect(repo.result, DealState.borrowed);
      expect(repo.changesSent?['handoffCode'], 'a' * 48);
      expect(find.text('Giao nhận thành công'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Xem biên nhận'), 120);
      await t.tap(find.text('Xem biên nhận'));
      await t.pumpAndSettle();
      expect(find.text('Biên nhận giao nhận'), findsOneWidget);
      await t.scrollUntilVisible(find.textContaining('receipt-1'), 120);
      expect(find.textContaining('receipt-1'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Gửi đánh giá một lần và mở lại giao dịch', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final repo = _Repo(sample(DealState.completed));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: ReviewInbox(repo)),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Đánh giá ngay'));
    await tester.tap(find.text('Đánh giá ngay'));
    await tester.pumpAndSettle();
    final choice = find.textContaining('5/5 · Hẹn đúng giờ');
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu đánh giá'));
    await tester.pumpAndSettle();
    expect(repo.community.sent.single['stars'], 5);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light,
        home: DealDetail(repo: repo, id: 'abc'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bạn đã đánh giá 5/5'), findsOneWidget);
    expect(find.text('Đánh giá người giao dịch'), findsNothing);
  });

  test('Tác động đếm một lần theo mã và tách tháng, kể cả tháng nhuận', () {
    final d = sample(DealState.completed);
    d.data['at'] = Timestamp.fromDate(DateTime(2024, 2, 29));
    final loan = Deal('loan', {
      ...sample(DealState.returned, mode: 'borrow').data,
      'at': Timestamp.fromDate(DateTime(2024, 3)),
    });
    final impact = Impact([
      d,
      d,
      loan,
      sample(DealState.cancelled),
      sample(DealState.borrowed, mode: 'borrow'),
    ]);
    expect(impact.items.length, 2);
    expect(impact.weeks(DateTime(2024, 2)), [0, 0, 0, 0, 1]);
    expect(impact.month(DateTime(2024, 3)).items.single.id, 'loan');
    expect(averageStars([4, 5]), '4,5/5 · 2 đánh giá');
  });
  testWidgets('Huy hiệu và báo cáo tháng trên màn hình nhỏ', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final repo = _Repo(sample(DealState.completed));
    for (final page in [
      GreenJourney(repo),
      GreenJourney(repo, monthly: true),
      GreenJourney(repo, threshold: 1),
    ]) {
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), theme: AppTheme.light, home: page),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('HUY HIỆU ĐÃ MỞ KHÓA'), findsOneWidget);
  });

  test('Chỉ bên nhận được chấp nhận đề nghị hoặc lịch', () {
    final offer = sample(DealState.offered);
    expect(offer.actions('buyer'), [DealState.withdrawn]);
    expect(offer.actions('seller'), contains(DealState.accepted));
    expect(offer.actions('third'), isEmpty);
    expect(
      sample(DealState.counter, actor: 'seller').actions('buyer'),
      contains(DealState.accepted),
    );
    expect(
      sample(DealState.proposed).actions('buyer'),
      isNot(contains(DealState.scheduled)),
    );
    expect(
      sample(DealState.proposed).actions('seller'),
      contains(DealState.scheduled),
    );
    expect(sample(DealState.completed).actions('buyer'), isEmpty);
  });
  test('Tặng miễn phí và mượn cần hai bên xác nhận trả', () {
    final gift = sample(DealState.offered, mode: 'giveAway');
    expect(gift.terms, contains('Miễn phí'));
    expect(gift.actions('seller'), isNot(contains(DealState.counter)));
    expect(sample(DealState.handed, mode: 'borrow').actions('buyer'), [
      DealState.borrowed,
    ]);
    expect(sample(DealState.borrowed, mode: 'borrow').actions('buyer'), [
      DealState.returning,
    ]);
    expect(sample(DealState.returning, mode: 'borrow').actions('seller'), [
      DealState.returned,
    ]);
    expect(
      sample(DealState.returning, mode: 'borrow').actions('buyer'),
      isEmpty,
    );
  });
  testWidgets('Reschedule a legacy appointment with a shared VKU point', (
    tester,
  ) async {
    final deal = sample(DealState.scheduled);
    deal.data['meeting'] = Timestamp.fromDate(
      DateTime.now().add(const Duration(days: 2)),
    );
    deal.data['place'] = 'Thư viện';
    final repo = _Repo(deal);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: ScheduleForm(repo: repo, deal: deal),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Địa điểm cũ'), findsOneWidget);
    final target = find.text('Bến xe buýt Việt Hàn');
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi lịch'));
    await tester.pumpAndSettle();
    expect(repo.result, DealState.proposed);
    expect(repo.changesSent?['place'], 'Bến xe buýt Việt Hàn');
    expect(repo.changesSent?['campusPoint'], {
      'id': 'vku-bus',
      'latE6': 15973930,
      'lngE6': 108254210,
    });
  });
  testWidgets('Người mua thấy lịch đã chốt và vẫn có thể đổi lịch', (
    tester,
  ) async {
    final deal = sample(DealState.scheduled);
    deal.data['meeting'] = Timestamp.fromDate(DateTime(2030));
    deal.data['place'] = 'Thư viện';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: DealDetail(
          repo: _Repo(deal, uid: 'buyer'),
          id: deal.id,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đã chốt lịch'), findsOneWidget);
    expect(find.text('Đổi lịch'), findsOneWidget);
    expect(find.textContaining('Đang chờ bên kia chốt lịch'), findsNothing);
  });
  testWidgets('Giao dịch trên màn hình nhỏ và khi mở bàn phím', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final repo = _Repo(sample(DealState.offered));
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final page in <Widget>[
        DealHistory(repo: repo),
        ProposalForm(
          repo: repo,
          item: MockListingRepository().getAllListings().first,
        ),
        ProposalForm.reply(repo: repo, deal: repo.deal),
        ScheduleForm(repo: repo, deal: sample(DealState.accepted)),
        DealDetail(repo: _Repo(sample(DealState.completed)), id: 'abc'),
        DealDetail(repo: repo, id: 'abc'),
      ]) {
        tester.view.viewInsets = FakeViewPadding(
          bottom: page is ProposalForm || page is ScheduleForm ? 280 : 0,
        );
        await tester.pumpWidget(
          MaterialApp(key: UniqueKey(), theme: theme, home: page),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
    await tester.tap(find.text('Chấp nhận'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(repo.result, DealState.accepted);
  });
}
