import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/features/marketplace/data/cover_palette.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/presentation/widgets/listing_cards.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('four V2 covers match their design tones', () async {
    for (final item in {
      'lamp': CoverTone.mint,
      'books': CoverTone.cream,
      'bike': CoverTone.coral,
      'chair': CoverTone.lavender,
    }.entries) {
      expect(
        await CoverPalette.detect('assets/v2/${item.key}.webp'),
        item.value,
        reason: item.key,
      );
      expect(CoverTone.parse(item.value.hex), item.value);
    }
  });
  test(
    'neutral, dark and unreadable images can use category fallback',
    () async {
      expect(CoverPalette.classify(123, 125, 121), isNull);
      expect(CoverPalette.classify(12, 4, 31), isNull);
      expect(CoverPalette.classify(115, 170, 251), CoverTone.sky);
      expect(CoverPalette.classify(250, 175, 215), CoverTone.blush);
      expect(CoverTone.parse('#000000'), isNull);
      expect(await CoverPalette.detect('missing-file.jpg'), isNull);
      expect(CoverTone.fallback('Di chuyển'), CoverTone.coral);
    },
  );
  testWidgets(
    'legacy chair derives lavender despite sharing category with lamp',
    (tester) async {
      final chair = MockListingRepository().getAllListings()[2];
      await tester.runAsync(() => CoverPalette.detect(chair.imageUrls.first));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListingGridCard(listing: chair, onTap: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is Material && w.color == CoverTone.lavender.color,
        ),
        findsOneWidget,
      );
    },
  );
  const dir = String.fromEnvironment('COVER_FIXTURES');
  if (dir.isNotEmpty) {
    test('check real uploaded covers', () async {
      for (final entry in [
        CoverTone.cream,
        CoverTone.coral,
        CoverTone.lavender,
        CoverTone.mint,
      ].asMap().entries) {
        final bytes = await File('$dir/${entry.key}.jpg').readAsBytes();
        expect(await CoverPalette.decode(bytes), entry.value);
      }
    });
  }
}
