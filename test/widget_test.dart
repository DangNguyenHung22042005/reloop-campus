import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/app/app.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
import 'package:reloop_campus/features/auth/presentation/onboarding_screen.dart';
import 'package:reloop_campus/features/listing/presentation/my_listings_screen.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';

void main() {
  testWidgets('opens the ReLoop onboarding flow', (tester) async {
    await tester.pumpWidget(const ReLoopCampusApp());

    expect(find.text('ReLoop'), findsOneWidget);
    expect(find.text('Campus'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Đồ cũ,\nchất mới.'), findsOneWidget);
    expect(find.text('Bắt đầu'), findsOneWidget);
  });

  testWidgets('my listing cards adapt to larger device text', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MarketplaceStore(MockListingRepository());
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.2),
          ),
          child: MyListingsScreen(store: store),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Ghế gấp'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('welcome and login fit a short phone with the keyboard open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const OnboardingScreen()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final start = find.text('Bắt đầu');
    expect(start.hitTestable(), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mua, bán, tặng, đổi và mượn ngay trong campus.'),
      100,
    );
    await tester.pumpAndSettle();
    expect(start.hitTestable(), findsOneWidget);
    await tester.tap(start);
    await tester.pumpAndSettle();
    final email = find.byType(TextFormField);
    await tester.scrollUntilVisible(
      email,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(email, 'sinhvien@truong.edu.vn');
    tester.view.viewInsets = const FakeViewPadding(bottom: 285);
    await tester.pumpAndSettle();
    expect(find.text('sinhvien@truong.edu.vn'), findsOneWidget);
    final guest = find.text('Tiếp tục với tài khoản khách');
    await tester.scrollUntilVisible(
      guest,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(guest.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
