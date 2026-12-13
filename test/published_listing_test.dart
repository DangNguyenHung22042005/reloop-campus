import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/listing/presentation/create_listing_screen.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';

void main() {
  for (final editing in [false, true]) {
    testWidgets(
      'listing confirmation stays usable on short phones (edit: $editing)',
      (tester) async {
        final repo = MockListingRepository();
        final store = MarketplaceStore(
          repo,
          seller: () => MockListingRepository.linh,
        );
        addTearDown(store.dispose);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        for (final size in [const Size(360, 800), const Size(320, 568)]) {
          await tester.binding.setSurfaceSize(size);
          var tapped = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                bottomNavigationBar: const SizedBox(height: 84),
                body: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    padding: const EdgeInsets.only(top: 42),
                    textScaler: TextScaler.linear(size.width == 320 ? 1.4 : 1),
                  ),
                  child: PublishedListingView(
                    key: ValueKey(size),
                    listing: repo.getAllListings().first.copyWith(
                      title: 'Bàn phím cơ Attack Shark',
                      price: 500000,
                    ),
                    store: store,
                    isEditing: editing,
                    onManage: () => tapped = true,
                    onCreateAnother: () => tapped = true,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final last = find.text(
            editing ? 'Quay lại quản lý' : 'Tạo thêm một tin khác',
          );
          await tester.ensureVisible(last);
          await tester.pumpAndSettle();
          for (final label in [
            'Xem tin đăng',
            if (!editing) 'Quản lý tin của tôi',
          ]) {
            expect(find.text(label).hitTestable(), findsOneWidget);
          }
          await tester.tap(last);
          expect(tapped, isTrue);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
