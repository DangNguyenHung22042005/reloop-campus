import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_campus/features/marketplace/application/marketplace_store.dart';
import 'package:reloop_campus/features/marketplace/data/mock_listing_repository.dart';
import 'package:reloop_campus/features/marketplace/domain/marketplace_models.dart';

void main() {
  late MarketplaceStore store;

  setUp(() {
    store = MarketplaceStore(MockListingRepository());
  });

  tearDown(() {
    store.dispose();
  });

  test('search filters listings by title', () {
    store.setQuery('giáo trình', addToHistory: true);

    expect(store.filteredListings, hasLength(1));
    expect(store.filteredListings.single.id, 'ux-books');
    expect(store.searchHistory.first, 'giáo trình');
  });

  test('saved listing state is shared and reversible', () {
    expect(store.isSaved('lamp-led'), isTrue);

    store.toggleSaved('lamp-led');
    expect(store.isSaved('lamp-led'), isFalse);

    store.toggleSaved('lamp-led');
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

  test('published listing is shared across discovery and seller listings', () {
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

    store.publishListing(listing);

    expect(store.listings.first.id, 'new-listing');
    expect(store.featuredListings.first.id, 'new-listing');
    expect(store.myListings.first.id, 'new-listing');
    expect(store.listingById('new-listing'), same(listing));
  });
}
