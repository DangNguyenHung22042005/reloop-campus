import 'package:flutter/foundation.dart';

import '../domain/listing_repository.dart';
import '../domain/marketplace_models.dart';

class MarketplaceStore extends ChangeNotifier {
  MarketplaceStore(ListingRepository repository)
    : _listings = repository.getAllListings().toList(),
      _savedIds = {'lamp-led', 'ux-books', 'ergonomic-chair', 'mini-bike'};

  final List<Listing> _listings;
  final Set<String> _savedIds;
  final List<String> _searchHistory = [];

  String _query = '';
  String _selectedCategory = 'Tất cả';
  bool _withinOneKm = false;
  bool _underTwoHundredThousand = false;
  bool _goodCondition = false;
  ListingSort _sort = ListingSort.relevant;

  List<Listing> get listings => _listings
      .where((listing) => listing.status == ListingStatus.active)
      .toList(growable: false);
  List<Listing> get featuredListings => _listings
      .where(
        (listing) => listing.featured && listing.status == ListingStatus.active,
      )
      .toList(growable: false);
  List<Listing> get myListings => _listings
      .where((listing) => listing.seller.id == currentSeller.id)
      .toList(growable: false);
  List<Listing> get savedListings => _listings
      .where(
        (listing) =>
            _savedIds.contains(listing.id) &&
            listing.status == ListingStatus.active,
      )
      .toList(growable: false);
  List<String> get searchHistory => List.unmodifiable(_searchHistory);
  String get query => _query;
  String get selectedCategory => _selectedCategory;
  bool get withinOneKm => _withinOneKm;
  bool get underTwoHundredThousand => _underTwoHundredThousand;
  bool get goodCondition => _goodCondition;
  ListingSort get sort => _sort;
  Seller get currentSeller => _listings
      .firstWhere((listing) => listing.seller.id == 'seller-linh')
      .seller;

  List<Listing> get filteredListings {
    final normalized = _query.trim().toLowerCase();
    final result = _listings.where((listing) {
      if (listing.status != ListingStatus.active) return false;
      final matchesQuery =
          normalized.isEmpty ||
          listing.title.toLowerCase().contains(normalized) ||
          listing.category.toLowerCase().contains(normalized);
      final matchesCategory =
          _selectedCategory == 'Tất cả' ||
          listing.category == _selectedCategory;
      final matchesDistance = !_withinOneKm || listing.distanceKm <= 1;
      final matchesPrice =
          !_underTwoHundredThousand ||
          listing.price == null ||
          listing.price! <= 200000;
      final matchesCondition =
          !_goodCondition ||
          listing.condition == ItemCondition.good ||
          listing.condition == ItemCondition.likeNew ||
          listing.condition == ItemCondition.newItem;
      return matchesQuery &&
          matchesCategory &&
          matchesDistance &&
          matchesPrice &&
          matchesCondition;
    }).toList();

    switch (_sort) {
      case ListingSort.nearest:
        result.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case ListingSort.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case ListingSort.priceLowToHigh:
        result.sort((a, b) => (a.price ?? 0).compareTo(b.price ?? 0));
      case ListingSort.relevant:
        break;
    }
    return result;
  }

  bool isSaved(String listingId) => _savedIds.contains(listingId);

  void toggleSaved(String listingId) {
    if (!_savedIds.add(listingId)) _savedIds.remove(listingId);
    notifyListeners();
  }

  void setQuery(String value, {bool addToHistory = false}) {
    _query = value;
    if (addToHistory && value.trim().isNotEmpty) {
      _searchHistory.remove(value.trim());
      _searchHistory.insert(0, value.trim());
      if (_searchHistory.length > 5) _searchHistory.removeLast();
    }
    notifyListeners();
  }

  void setCategory(String value) {
    _selectedCategory = value;
    notifyListeners();
  }

  void toggleWithinOneKm() {
    _withinOneKm = !_withinOneKm;
    notifyListeners();
  }

  void toggleUnderTwoHundredThousand() {
    _underTwoHundredThousand = !_underTwoHundredThousand;
    notifyListeners();
  }

  void toggleGoodCondition() {
    _goodCondition = !_goodCondition;
    notifyListeners();
  }

  void setSort(ListingSort value) {
    _sort = value;
    notifyListeners();
  }

  void clearSearch() {
    _query = '';
    notifyListeners();
  }

  void resetSearchAndFilters() {
    _query = '';
    _withinOneKm = false;
    _underTwoHundredThousand = false;
    _goodCondition = false;
    _sort = ListingSort.relevant;
    notifyListeners();
  }

  void publishListing(Listing listing) {
    _listings.insert(0, listing);
    notifyListeners();
  }

  bool updateListing(Listing listing) {
    final index = _listings.indexWhere((item) => item.id == listing.id);
    if (index == -1 || listing.seller.id != currentSeller.id) return false;
    _listings[index] = listing;
    notifyListeners();
    return true;
  }

  bool deleteListing(String listingId) {
    final index = _listings.indexWhere(
      (listing) =>
          listing.id == listingId && listing.seller.id == currentSeller.id,
    );
    if (index == -1) return false;
    _listings.removeAt(index);
    _savedIds.remove(listingId);
    notifyListeners();
    return true;
  }

  bool changeListingStatus(String listingId, ListingStatus status) {
    final listing = listingById(listingId);
    if (listing == null || listing.seller.id != currentSeller.id) return false;
    return updateListing(listing.copyWith(status: status));
  }

  Listing? listingById(String id) {
    for (final listing in _listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  List<Listing> listingsBySeller(String sellerId) => _listings
      .where(
        (listing) =>
            listing.seller.id == sellerId &&
            listing.status == ListingStatus.active,
      )
      .toList(growable: false);
}
