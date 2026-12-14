import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/features/safety/presentation/moderation_screen.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';

void main() {
  test('Admin filters distinguish hidden, held and moderated listings and combine criteria', () {
    final filters = AdminFilters()
      ..status = 'hidden'
      ..type = 'Điện tử'
      ..mode = 'sell'
      ..search = 'den ban';
    final d = {
      'title': 'Đèn bàn',
      'category': 'Điện tử',
      'exchangeModes': ['sell'],
      'status': 'hidden',
    };
    bool accepts(Data overrides) =>
        filters.matches('listings', 'id', {...d, ...overrides}, false);
    expect(accepts({}), isTrue);
    for (final change in [
      {'hold': 'deal'},
      {'status': 'moderated'},
      {'category': 'Sách'},
      {
        'exchangeModes': ['swap'],
      },
      {'status': 'active'},
    ]) {
      expect(accepts(change), isFalse);
    }
    filters.status = 'held';
    expect(accepts({'hold': 'deal'}), isTrue);
    filters.status = 'all';
    expect(accepts({'status': 'deleted'}), isFalse);
  });
  test('Accounts, reports and audit filters', () {
    final f = AdminFilters()..status = 'locked';
    expect(f.matches('accounts', 'u', {}, true), isTrue);
    expect(f.matches('accounts', 'u', {}, false), isFalse);
    f
      ..status = 'resolved'
      ..type = 'user';
    expect(
      f.matches('reports', 'r', {
        'targetType': 'user',
        'status': 'resolved',
      }, false),
      isTrue,
    );
    f
      ..status = 'hide'
      ..type = 'listings';
    expect(
      f.matches('audit', 'a', {'action': 'hide', 'kind': 'listings'}, false),
      isTrue,
    );
    expect(
      f.matches('audit', 'a', {'action': 'restore', 'kind': 'listings'}, false),
      isFalse,
    );
  });
  testWidgets('Narrow listing filter counts and clear', (t) async {
    final f = AdminFilters();
    final input = TextEditingController();
    addTearDown(input.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 288,
              child: StatefulBuilder(
                builder: (context, update) => AdminFilterBar(
                  section: 'listings',
                  filters: f,
                  counts: const {'moderated': 2},
                  controller: input,
                  changed: () => update(() {}),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Quản trị đã ẩn (2)'));
    await t.pumpAndSettle();
    expect(f.status, 'moderated');
    await t.enterText(find.byType(TextField), 'đèn');
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Xóa bộ lọc'));
    await t.tap(find.text('Xóa bộ lọc'));
    await t.pumpAndSettle();
    expect(f.applied, isFalse);
    expect(input.text, isEmpty);
    expect(t.takeException(), isNull);
  });

  test('Explicit grants only', () {
    expect(rights(null), isEmpty);
    expect(rights({'stats': 'true', 'review': true, 'unknown': true}), isEmpty);
    expect(rights({'accounts': false, 'reports': true}), ['reports']);
  });
  for (final size in [
    const Size(320, 640),
    const Size(800, 1000),
    const Size(1440, 900),
  ]) {
    testWidgets('Dashboard at $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: size.width == 800 ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: AdminLayout(
              allowed: sections.keys.toList(),
              active: 'stats',
              select: (_) {},
              body: const AdminOverview({
                'accounts': 7,
                'listings': 19,
                'active': 13,
                'deals': 5,
                'reused': 4,
                'categories': {'Điện tử': 9, 'Sách': 4},
              }),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('4 lượt tái sử dụng'), findsOneWidget);
      await t.drag(find.byType(ListView), const Offset(0, -1100));
      await t.pumpAndSettle();
      expect(find.text('Tin theo danh mục'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
