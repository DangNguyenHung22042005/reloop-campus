import 'dart:async';

import '../../../core/photo_uploader.dart';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../account/data/account_documents.dart';
import '../data/owned_listings_repository.dart';
import '../domain/listing_repository.dart';
import '../domain/marketplace_models.dart';

class MarketplaceStore extends ChangeNotifier {
  MarketplaceStore(
    ListingRepository repository, {
    required Seller Function() seller,
    AccountDocuments? documents,
    Set<String> initialSavedIds = const {},
  }) : _listings = repository.getAllListings().toList(),
       _seller = seller,
       _documents = documents,
       _owned = documents == null
           ? null
           : OwnedListingsRepository(seller().id, documents),
       _savedIds = initialSavedIds.toSet();

  final List<Listing> _listings;
  final Set<String> _savedIds;
  final Seller Function() _seller;
  final AccountDocuments? _documents;
  final OwnedListingsRepository? _owned;
  final _pendingSavedIds = <String>{};
  final _pendingListings = <String>{};
  bool _disposed = false;
  bool syncFailed = false;
  bool loading = false;
  bool feedFailed = false;
  StreamSubscription<List<Listing>>? _feed;
  final _remoteIds = <String>{};
  void _watchFeed() {
    if (_feed != null && !feedFailed) return;
    _feed?.cancel();
    _feed = _owned!.watchOthers().listen(
      (rows) {
        if (_disposed) return;
        feedFailed = false;
        _listings.removeWhere((l) => _remoteIds.contains(l.id));
        _remoteIds.clear();
        final local = _listings.map((l) => l.id).toSet();
        for (final item in rows) {
          if (!local.contains(item.id) && _remoteIds.add(item.id)) {
            _listings.add(item);
          }
        }
        _sortFeed();
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed) return;
        feedFailed = true;
        debugPrint('Listing feed: $error');
        notifyListeners();
      },
    );
  }

  void _sortFeed() {
    final mine = currentSeller.id;
    final live =
        _listings
            .where((l) => l.seller.id == mine || _remoteIds.contains(l.id))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _listings.removeWhere(
      (l) => l.seller.id == mine || _remoteIds.contains(l.id),
    );
    _listings.insertAll(0, live);
  }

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
  Seller get currentSeller => _seller();

  Future<void> sync() async {
    final documents = _documents;
    if (documents == null ||
        loading ||
        _disposed ||
        _pendingSavedIds.isNotEmpty ||
        _pendingListings.isNotEmpty) {
      return;
    }
    _watchFeed();
    loading = true;
    notifyListeners();
    try {
      final owned = await _owned!.load(currentSeller);
      final saved = await documents.read('savedListings');
      if (_disposed) return;
      _listings.removeWhere((listing) => listing.seller.id == currentSeller.id);
      _listings.insertAll(0, owned);
      _sortFeed();
      _savedIds
        ..clear()
        ..addAll(saved.map((entry) => entry['id'] as String));
      syncFailed = false;
    } catch (_) {
      syncFailed = true;
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _feed?.cancel();
    super.dispose();
  }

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

  Future<bool> toggleSaved(String listingId) async {
    if (loading || _disposed) return false;
    if (!_pendingSavedIds.add(listingId)) return true;
    final wasSaved = isSaved(listingId);
    try {
      if (wasSaved) {
        await _documents?.delete('savedListings', listingId);
        _savedIds.remove(listingId);
      } else {
        await _documents?.write('savedListings', listingId, {
          'savedAt': FieldValue.serverTimestamp(),
        });
        _savedIds.add(listingId);
      }
      if (!_disposed) notifyListeners();
      return true;
    } catch (_) {
      return false;
    } finally {
      _pendingSavedIds.remove(listingId);
    }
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

  Future<Listing?> publishListing(Listing listing, {UploadTask? task}) async {
    if (loading || _disposed || listing.seller.id != currentSeller.id) {
      return null;
    }
    final existing = listingById(listing.id);
    if (existing != null) {
      return existing.seller.id == currentSeller.id ? existing : null;
    }
    if (!_pendingListings.add(listing.id)) return null;
    try {
      final saved = await _owned?.save(listing, task: task) ?? listing;
      if (_disposed) return null;
      _listings.removeWhere((item) => item.id == saved.id);
      _listings.insert(0, saved);
      notifyListeners();
      return saved;
    } finally {
      _pendingListings.remove(listing.id);
    }
  }

  Future<bool> updateListing(Listing listing, {UploadTask? task}) async {
    final index = _listings.indexWhere((item) => item.id == listing.id);
    if (loading ||
        _disposed ||
        index == -1 ||
        listing.seller.id != currentSeller.id ||
        _listings[index].seller.id != currentSeller.id) {
      return false;
    }
    if (!_pendingListings.add(listing.id)) return false;
    try {
      final saved = await _owned?.save(listing, task: task) ?? listing;
      if (_disposed) return false;
      final updatedIndex = _listings.indexWhere(
        (item) => item.id == listing.id,
      );
      if (updatedIndex == -1) return false;
      _listings[updatedIndex] = saved;
      notifyListeners();
      return true;
    } finally {
      _pendingListings.remove(listing.id);
    }
  }

  Future<bool> deleteListing(String listingId) async {
    final index = _listings.indexWhere(
      (listing) =>
          listing.id == listingId && listing.seller.id == currentSeller.id,
    );
    if (loading ||
        _disposed ||
        index == -1 ||
        !_pendingListings.add(listingId)) {
      return false;
    }
    try {
      await _owned?.delete(_listings[index]);
      if (_disposed) return false;
      _listings.removeWhere((item) => item.id == listingId);
      notifyListeners();
      return true;
    } finally {
      _pendingListings.remove(listingId);
    }
  }

  Future<bool> changeListingStatus(
    String listingId,
    ListingStatus status,
  ) async {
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
