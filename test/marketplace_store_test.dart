import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/domain/marketplace_models.dart';

void main() {
  late MarketplaceStore store;

  setUp(() {
    store = MarketplaceStore(
      MockListingRepository(),
      seller: () => MockListingRepository.linh,
      initialSavedIds: {'lamp-led'},
    );
  });

  tearDown(() {
    store.dispose();
  });

  test('search filters listings by title', () {
    store.setQuery('nhập môn', addToHistory: true);

    expect(store.filteredListings, hasLength(1));
    expect(store.filteredListings.single.id, 'ux-books');
    expect(store.searchHistory.first, 'nhập môn');
  });

  test('saved listing state is shared and reversible', () async {
    expect(store.isSaved('lamp-led'), isTrue);

    await store.toggleSaved('lamp-led');
    expect(store.isSaved('lamp-led'), isFalse);

    await store.toggleSaved('lamp-led');
    expect(store.isSaved('lamp-led'), isTrue);
  });

  test('quick filters and sorting can be reset', () {
    store.toggleWithinOneKm();
    store.toggleUnderTwoHundredThousand();
    store.setSort(ListingSort.nearest);

    expect(
      store.filteredListings.every((listing) => listing.distanceKm <= 1),
      isTrue,
    );

    store.resetSearchAndFilters();

    expect(store.withinOneKm, isFalse);
    expect(store.underTwoHundredThousand, isFalse);
    expect(store.sort, ListingSort.relevant);
    expect(store.filteredListings, hasLength(store.listings.length));
  });

  test(
    'published listing is shared across discovery and seller listings',
    () async {
      final listing = Listing(
        id: 'new-listing',
        title: 'Bàn học gấp gọn',
        description: 'Bàn còn tốt và phù hợp phòng ký túc xá.',
        imageUrls: const ['https://example.com/table.jpg'],
        price: 180000,
        category: 'Nội thất',
        condition: ItemCondition.good,
        conditionLabel: 'Tình trạng tốt',
        exchangeModes: const [ExchangeMode.sell],
        distanceKm: .3,
        location: 'KTX A',
        seller: store.currentSeller,
        createdAt: DateTime(2026, 11, 4),
        featured: true,
        conditionDetail: const ListingConditionDetail(
          functionality: 'Hoạt động bình thường',
          appearance: 'Có dấu hiệu sử dụng nhẹ',
          accessories: 'Không có',
          cleanliness: 'Đã vệ sinh',
          score: 4,
        ),
      );

      await store.publishListing(listing);

      expect(store.listings.first.id, 'new-listing');
      expect(store.featuredListings.first.id, 'new-listing');
      expect(store.myListings.first.id, 'new-listing');
      expect(store.listingById('new-listing'), same(listing));
    },
  );

  test('listing can be updated without changing its identity', () async {
    final original = store.myListings.first;
    final updated = original.copyWith(
      title: 'Tiêu đề đã chỉnh sửa',
      price: 99000,
    );

    expect(await store.updateListing(updated), isTrue);

    expect(store.listingById(original.id)?.title, 'Tiêu đề đã chỉnh sửa');
    expect(store.listingById(original.id)?.price, 99000);
    expect(store.myListings.length, greaterThan(0));
  });

  test(
    'hidden and sold listings leave discovery but remain in my listings',
    () async {
      final listing = store.myListings.first;

      expect(
        await store.changeListingStatus(listing.id, ListingStatus.hidden),
        isTrue,
      );
      expect(store.listings.any((item) => item.id == listing.id), isFalse);
      expect(
        store.filteredListings.any((item) => item.id == listing.id),
        isFalse,
      );
      expect(store.myListings.any((item) => item.id == listing.id), isTrue);

      expect(
        await store.changeListingStatus(listing.id, ListingStatus.sold),
        isTrue,
      );
      expect(store.listingById(listing.id)?.status, ListingStatus.sold);
    },
  );

  test('listing can be deleted from all collections', () async {
    final listing = store.myListings.first;

    expect(await store.deleteListing(listing.id), isTrue);

    expect(store.listingById(listing.id), isNull);
    expect(store.myListings.any((item) => item.id == listing.id), isFalse);
    expect(store.listings.any((item) => item.id == listing.id), isFalse);
  });

  test('a different UID cannot change or delete a seller listing', () async {
    final listing = store.listingById('lamp-led')!;
    expect(store.myListings, isNot(contains(listing)));
    expect(
      await store.updateListing(listing.copyWith(title: 'Tên giả')),
      isFalse,
    );
    expect(await store.deleteListing(listing.id), isFalse);
    expect(
      await store.changeListingStatus(listing.id, ListingStatus.sold),
      isFalse,
    );
    expect(store.listingById(listing.id), same(listing));
  });
}
