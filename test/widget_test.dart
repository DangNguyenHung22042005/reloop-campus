import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/app/app.dart';
import 'package:reloop_campus/core/theme/app_theme.dart';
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

    expect(find.text('Biến đồ cũ thành'), findsOneWidget);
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

    expect(find.text('Đèn bàn học LED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
