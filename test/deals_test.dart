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

void main() {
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
