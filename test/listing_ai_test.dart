import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/listing/application/listing_ai.dart';
import 'package:reloop_campus/features/listing/presentation/create_listing_screen.dart';
import 'package:reloop_campus/features/listing/presentation/listing_ai_review.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/cover_palette.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final lamp = PhotoIdeas.rank([
    (label: 'table lamp', score: .7),
  ], CoverTone.mint);
  test('Model and labels bundled, no remote images', () async {
    final model = await rootBundle.load('assets/ai/efficientnet_lite0.tflite');
    expect(String.fromCharCodes(model.buffer.asUint8List(4, 4)), 'TFL3');
    final labels = (await rootBundle.loadString('assets/ai/labels.txt'))
        .trim()
        .split(RegExp(r'\r?\n'));
    expect(labels.length, 1000);
    for (final group in products.keys) {
      for (final label in group.split('|')) {
        expect(labels, contains(label));
      }
    }
    await expectLater(
      analyzeListingPhoto('https://example.com/test.jpg'),
      throwsArgumentError,
    );
  });
  test('Vietnamese mapping, uncertain results and unknown labels', () {
    expect(lamp.options.first.name, 'Đèn bàn');
    expect(lamp.options.first.category, 'Nội thất');
    expect(lamp.uncertain, false);
    expect(
      PhotoIdeas.rank([
        (label: 'wallet', score: .21),
        (label: 'binder', score: .1),
      ], null).uncertain,
      true,
    );
    expect(
      PhotoIdeas.rank([(label: 'dog', score: .99)], null).options,
      isEmpty,
    );
  });
  testWidgets('Edits survive new suggestions, color selection and keyboard', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    ListingEdits? result;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () async {
                result = await Navigator.push<ListingEdits>(
                  c,
                  MaterialPageRoute(
                    builder: (_) => ListingAiReview(
                      path: 'assets/v2/lamp.webp',
                      analyze: (_) async => lamp,
                      title: 'Tên đã nhập',
                      description: 'Mô tả do người dùng viết',
                      category: 'Sách',
                      protectCategory: true,
                      isCover: true,
                    ),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    expect(find.text('Tên đã nhập'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'Tên tự sửa');
    t.view.viewInsets = const FakeViewPadding(bottom: 290);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    t.view.resetViewInsets();
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('San hô'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      t.element(find.text('San hô')),
      alignment: .4,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('San hô'));
    await t.pumpAndSettle();
    await t.tap(find.text('Áp dụng vào bản nháp'));
    await t.pumpAndSettle();
    expect(result?.title, 'Tên tự sửa');
    expect(result?.description, 'Mô tả do người dùng viết');
    expect(result?.category, 'Sách');
    expect(result?.tone, CoverTone.coral);
  });
  testWidgets(
    'AI error, cancel, retry and explicit apply preserve price and draft',
    (t) async {
      final store = MarketplaceStore(
        MockListingRepository(),
        seller: () => MockListingRepository.linh,
      );
      addTearDown(store.dispose);
      var fail = true;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: CreateListingScreen(
              store: store,
              analyze: (_) async {
                if (fail) throw StateError('offline');
                return lamp;
              },
            ),
          ),
        ),
      );
      Future<void> tap(String label) async {
        await t.tap(find.text(label).last);
        await t.pumpAndSettle();
      }

      await tap('Nhập thông tin');
      await t.enterText(find.byType(TextField).first, 'Tiêu đề của tôi');
      await t.enterText(find.byType(TextField).at(1), '123000');
      await tap('Gợi ý bằng AI');
      await tap('Thử ảnh đèn bàn');
      expect(find.text('Thử lại'), findsOneWidget);
      await tap('Quay lại nhập thủ công');
      expect(find.text('Tiêu đề của tôi'), findsOneWidget);
      await tap('Gợi ý bằng AI');
      await tap('Thử ảnh đèn bàn');
      fail = false;
      await tap('Thử lại');
      await tap('Áp dụng vào bản nháp');
      expect(find.text('Tiêu đề của tôi'), findsOneWidget);
      expect(find.text('123000'), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField).last).controller!.text,
        contains('Từ khóa: đèn học'),
      );
      expect(
        t
            .widgetList<ChoiceChip>(find.byType(ChoiceChip))
            .any((c) => c.selected),
        false,
      );
    },
  );
}
