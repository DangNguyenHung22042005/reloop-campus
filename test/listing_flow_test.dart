import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/core/photo_uploader.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/data/owned_listings_repository.dart';
import 'package:reloop_campus/features/listing/presentation/create_listing_screen.dart';
import 'package:reloop_campus/features/account/data/account_documents.dart';

class _Network extends PhotoUploader {
  final calls = <String>[];
  bool offline = true;
  @override
  Future<String> upload(
    String uid,
    String path,
    PhotoKind kind, {
    String? listingId,
    UploadTask? task,
  }) async {
    calls.add(path);
    if (path == 'b' && offline) throw const PhotoUploadException('offline');
    return 'https://res.cloudinary.com/wcczxccd/image/upload/v1/$path.jpg';
  }
}

class _Memory implements AccountDocuments {
  final rows = <String, Map<String, dynamic>>{};
  @override
  Future<void> write(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    rows[id] = data;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Changing or removing a VKU point replaces its coordinates', () async {
    final docs = _Memory();
    final repo = OwnedListingsRepository('u', docs);
    final item = MockListingRepository().getAllListings().first;
    final pinned = await repo.save(item.copyWith(location: 'Khu E · VKU'));
    expect(docs.rows[item.id]!['campusPoint'], {
      'id': 'vku-e',
      'latE6': 15975570,
      'lngE6': 108252270,
    });
    await repo.save(pinned.copyWith(location: 'Thư viện'));
    expect(docs.rows[item.id]!.containsKey('campusPoint'), isFalse);
  });
  test(
    'save color, preserve on edit and recalculate after cover reorder',
    () async {
      final docs = _Memory();
      final repo = OwnedListingsRepository('u', docs);
      final item = MockListingRepository().getAllListings().first.copyWith(
        imageUrls: ['assets/v2/lamp.webp', 'assets/v2/chair.webp'],
      );
      final saved = await repo.save(item);
      expect(docs.rows[item.id]!['cardColor'], '#D9F1D8');
      expect(saved.copyWith(title: 'Updated').cardColor, saved.cardColor);
      final edit = saved.copyWith(imageUrls: saved.imageUrls.reversed.toList());
      expect(edit.cardColor, isNull);
      await repo.save(edit);
      expect(docs.rows[item.id]!['cardColor'], '#DCD1F5');
    },
  );
  test('network interruption, cancellation and retry only publish a complete listing', () async {
    final photos = _Network();
    final docs = _Memory();
    final repo = OwnedListingsRepository(
      'u',
      docs,
      uploader: photos,
      detectTone: (_) async => null,
    );
    final item = MockListingRepository().getAllListings().first.copyWith(
      imageUrls: ['a', 'b'],
    );
    await expectLater(repo.save(item), throwsA(isA<PhotoUploadException>()));
    expect(docs.rows, isEmpty);
    final cancel = UploadTask((_, _) {})..cancel();
    await expectLater(
      repo.save(item, task: cancel),
      throwsA(isA<PhotoUploadException>()),
    );
    expect(docs.rows, isEmpty);
    photos.offline = false;
    final saved = await repo.save(item);
    expect(photos.calls, ['a', 'b', 'b']);
    await repo.save(
      saved.copyWith(imageUrls: saved.imageUrls.reversed.toList()),
    );
    expect(docs.rows.keys, [item.id]);
    expect(docs.rows[item.id]!['coverUrl'], saved.imageUrls.last);
    await repo.delete(saved);
    expect(docs.rows[item.id]!['status'], 'deleted');
    expect(docs.rows[item.id]!.containsKey('imageUrls'), isFalse);
  });
  for (final mode in ['Đổi', 'Cho mượn']) {
    testWidgets('page 04 $mode on a compact screen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = MarketplaceStore(
        MockListingRepository(),
        seller: () => MockListingRepository.linh,
      );
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: CreateListingScreen(store: store)),
        ),
      );
      Future<void> tap(String text) async {
        final f = find.text(text).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tap(mode);
      await tap('Nhập thông tin');
      final inputs = [
        'Bàn phím cơ',
        if (mode == 'Đổi') 'Đèn bàn' else ...['3 ngày', 'Giữ khô'],
        'Bàn phím cơ dùng tốt',
      ];
      for (final (i, t) in inputs.indexed) {
        final field = i == 0
            ? find.byType(TextField).first
            : i == inputs.length - 1
            ? find.byType(TextField).last
            : find.widgetWithText(
                TextFormField,
                mode == 'Đổi'
                    ? 'Món muốn đổi'
                    : i == 1
                    ? 'Thời hạn'
                    : 'Điều kiện trả',
              );
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.enterText(field, t);
        await tester.pump();
      }
      await tap('Chọn danh mục');
      await tap('Thêm ảnh');
      await tap('Chụp ảnh hoặc tải lên');
      await tap('Dùng ảnh sản phẩm demo');
      await tap('Chọn điểm nhận');
      await tap('Khu K · Tòa E');
      await tap('Xem trước tin đăng');
      await tap('Đăng tin ngay');
      expect(find.text('Tin đăng đã được xuất bản!'), findsOneWidget);
      final saved = store.myListings.first;
      expect(saved.point?.id, 'vku-e');
      expect(saved.availability, isNotEmpty);
      if (mode == 'Đổi') {
        expect(saved.swapFor, 'Đèn bàn');
      } else {
        expect(saved.loanPeriod, '3 ngày');
        expect(saved.returnTerms, 'Giữ khô');
      }
    });
  }
}
