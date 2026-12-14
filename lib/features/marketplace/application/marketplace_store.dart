import 'dart:async';

import '../../../core/photo_uploader.dart';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../account/data/account_documents.dart';
import '../data/discovery_repository.dart';
import '../domain/discovery.dart';
import '../data/owned_listings_repository.dart';
import '../domain/listing_repository.dart';
import '../domain/listing_search.dart';
import '../domain/marketplace_models.dart';

class MarketplaceStore extends ChangeNotifier {
  MarketplaceStore(
    ListingRepository? repository, {
    required Seller Function() seller,
    AccountDocuments? documents,
    this.discovery,
    Set<String> initialSavedIds = const {},
  }) : _listings = repository?.getAllListings().toList() ?? <Listing>[],
       _seller = seller,
       _documents = documents,
       _owned = documents == null
           ? null
           : OwnedListingsRepository(seller().id, documents),
       _savedIds = initialSavedIds.toSet();

  final DiscoveryRepository? discovery;
  Discovery _history = const Discovery();
  Timestamp? _since;
  StreamSubscription<HistorySnapshot>? _historyListener;
  StreamSubscription<Map<String, int>>? _counts;
  Map<String, int> _popular = {};
  bool discoveryFailed = false,
      changingDiscovery = false,
      popularFailed = false;
  bool get hasInterests => _history.events.isNotEmpty;
  bool get historyReady => discovery == null || _since != null;
  bool get personalized =>
      historyReady && _history.enabled && !changingDiscovery;
  DateTime? get since => _since?.toDate();

  void startDiscovery() {
    final repo = discovery;
    if (repo == null || _disposed) return;
    _historyListener?.cancel();
    _counts?.cancel();
    _historyListener = repo.watch().listen(
      (snapshot) {
        if (_disposed) return;
        if (_since != snapshot.since) _searchHistory.clear();
        _since = snapshot.since;
        _history = snapshot.history;
        discoveryFailed = false;
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed) return;
        _since = null;
        _history = const Discovery();
        _searchHistory.clear();
        discoveryFailed = true;
        notifyListeners();
      },
    );
    _counts = repo.popular().listen(
      (counts) {
        if (_disposed) return;
        _popular = counts;
        popularFailed = false;
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed) return;
        popularFailed = true;
        notifyListeners();
      },
    );
  }

  Future<bool> resetDiscovery(bool enabled) async {
    if (changingDiscovery || !historyReady || _disposed) return false;
    changingDiscovery = true;
    notifyListeners();
    try {
      final repo = discovery;
      if (repo != null) await repo.reset(enabled, _since!);
      _history = Discovery(enabled: enabled);
      _searchHistory.clear();
      discoveryFailed = false;
      return true;
    } catch (_) {
      discoveryFailed = true;
      return false;
    } finally {
      changingDiscovery = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _record(Activity event, {String? seller}) async {
    if (_disposed || !personalized) return;
    final repo = discovery;
    if (repo == null) {
      _history = _history.record(event);
      notifyListeners();
      return;
    }
    try {
      await repo.record(event, _since!, seller: seller);
    } catch (_) {
      if (!_disposed) {
        discoveryFailed = true;
        notifyListeners();
      }
    }
  }

  void recordView(Listing item) {
    if (!_eligible(item)) return;
    unawaited(
      _record(
        Activity(Signal.view, item.id, item.category, '', DateTime.now()),
        seller: item.seller.id,
      ),
    );
  }

  void recordDeal({
    required String id,
    required String listing,
    required String title,
    required DateTime at,
    required bool complete,
  }) {
    if (!personalized ||
        since != null && at.isBefore(since!) ||
        DateTime.now().difference(at).inDays >= 90) {
      return;
    }
    final kind = complete ? Signal.complete : Signal.offer;
    if (_history.events.any((e) => e.kind == kind && e.id == id)) return;
    final category =
        listingById(listing)?.category ??
        _history.events
            .where(
              (e) =>
                  (e.id == listing || e.kind == Signal.offer && e.id == id) &&
                  e.category.isNotEmpty,
            )
            .firstOrNull
            ?.category ??
        '';
    unawaited(
      _record(Activity(kind, id, category, normalizeSearch(title), at)),
    );
  }

  bool _eligible(Listing item) =>
      item.published &&
      item.status == ListingStatus.active &&
      item.hold == null;
  List<Listing> get candidates => listings;
  List<Listing> get forYou => (personalized ? _history : const Discovery())
      .rank(candidates, DateTime.now());
  List<Listing> get recent => personalized ? _history.recent(candidates) : [];
  List<Listing> get freeItems =>
      candidates
          .where((i) => i.exchangeModes.contains(ExchangeMode.giveAway))
          .toList()
        ..sort(Discovery.newest);
  List<Listing> get popular =>
      candidates.where((i) => _popular.containsKey(i.id)).toList()
        ..sort((a, b) {
          final diff = _popular[b.id]!.compareTo(_popular[a.id]!);
          return diff != 0 ? diff : Discovery.newest(a, b);
        });
  List<Listing> similar(Listing item) => Discovery.similar(item, candidates);

  final List<Listing> _listings;
  final Set<String> _savedIds;
  final Seller Function() _seller;
  final AccountDocuments? _documents;
  final OwnedListingsRepository? _owned;
  final _pendingSavedIds = <String, Completer<bool>>{};
  final _pendingListings = <String>{};
  bool _disposed = false;
  bool syncFailed = false;
  bool loading = false;
  bool feedFailed = false;
  StreamSubscription<({List<Listing> items, bool more})>? _feed;
  static const pageSize = 12;
  int _limit = pageSize;
  int _homeCount = pageSize;
  int _searchCount = pageSize;
  int get searchCount => _searchCount;
  List<Listing> get homePage => featuredListings.take(_homeCount).toList();
  bool get hasMoreHome => featuredListings.length > _homeCount || more;
  void nextHome() {
    _homeCount += pageSize;
    if (more && _homeCount > featuredListings.length) {
      loadMore();
    } else {
      notifyListeners();
    }
  }

  void nextSearch() {
    _searchCount += pageSize;
    if (more && _searchCount > filteredListings.length) {
      loadMore();
    } else {
      notifyListeners();
    }
  }

  int _generation = 0;
  bool more = false, fetching = false, _completeRequested = false;
  bool get busy => loading || fetching;
  ExchangeMode? _mode;
  ExchangeMode? get mode => _mode;
  void setMode(ExchangeMode? value) {
    _searchCount = pageSize;
    _mode = value;
    requireCatalog();
    notifyListeners();
  }

  // Match older records as well as the first live window, for a campus-sized catalog.
  void requireCatalog() {
    if (_owned == null || _disposed) return;
    _completeRequested = true;
    if (more && !fetching && !feedFailed) loadMore();
  }

  void loadMore() {
    if (_disposed || fetching || !more) return;
    _limit += pageSize;
    _watchFeed();
    notifyListeners();
  }

  List<String> get unavailableSavedIds =>
      busy || more || feedFailed || syncFailed ? [] : _missingIds();
  List<String> _missingIds() {
    final visible = _visibleById;
    return _savedIds.where((id) => !visible.containsKey(id)).toList();
  }

  Map<String, Listing> get _visibleById => {for (final l in listings) l.id: l};
  final _remoteIds = <String>{};
  void _watchFeed() {
    if (_disposed) return;
    fetching = true;
    feedFailed = false;
    final generation = ++_generation;
    _feed?.cancel();
    _feed = _owned!
        .watchOthers(_limit)
        .listen(
          (page) {
            if (_disposed || generation != _generation) return;
            fetching = false;
            more = page.more;
            final rows = page.items;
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
            if (more && _completeRequested) {
              _limit *= 2;
              _watchFeed();
            }
            notifyListeners();
          },
          onError: (Object error) {
            if (_disposed || generation != _generation) return;
            fetching = false;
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
  ListingSort _sort = ListingSort.newest;

  List<Listing> get listings =>
      _listings.where(_eligible).toList(growable: false);
  List<Listing> get featuredListings => listings
      .where(
        (listing) => listing.featured && listing.status == ListingStatus.active,
      )
      .toList(growable: false);
  List<Listing> get myListings => _listings
      .where((listing) => listing.seller.id == currentSeller.id)
      .toList(growable: false);
  List<Listing> get savedListings {
    final visible = _visibleById;
    return _savedIds.map((id) => visible[id]).whereType<Listing>().toList();
  }

  List<String> get searchHistory => List.unmodifiable(_searchHistory);
  String get query => _query;
  String get selectedCategory => _selectedCategory;
  bool get withinOneKm => _withinOneKm;
  bool get underTwoHundredThousand => _underTwoHundredThousand;
  bool get goodCondition => _goodCondition;
  ListingSort get sort => _sort;
  Seller get currentSeller => _seller();

  StreamSubscription<List<Listing>>? _mine;
  void followOwnedListings() {
    _mine?.cancel();
    _mine = _owned
        ?.mine(currentSeller)
        .listen(
          (items) {
            if (_disposed) return;
            _listings.removeWhere((item) => item.seller.id == currentSeller.id);
            _listings.addAll(items);
            _sortFeed();
            notifyListeners();
          },
          onError: (Object e) {
            if (!_disposed) {
              syncFailed = true;
              notifyListeners();
            }
          },
        );
  }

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
      final saved = await documents.savedIds();
      if (_disposed) return;
      _listings.removeWhere((listing) => listing.seller.id == currentSeller.id);
      _listings.insertAll(0, owned);
      _sortFeed();
      _savedIds
        ..clear()
        ..addAll(saved);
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
    _historyListener?.cancel();
    _counts?.cancel();
    _mine?.cancel();
    _feed?.cancel();
    super.dispose();
  }

  List<Listing> get filteredListings {
    final terms = normalizeSearch(_query)
        .split(' ')
        .where((s) => s.isNotEmpty)
        .toList();
    final result = _listings.where((listing) {
      if (!_eligible(listing)) {
        return false;
      }
      if (_mode != null && !listing.exchangeModes.contains(_mode)) return false;
      final matchesQuery = matchesTerms(listing, terms);
      final matchesCategory =
          _selectedCategory == 'Tất cả' ||
          listing.category == _selectedCategory;
      final matchesDistance =
          !_withinOneKm || (listing.point?.campusKm ?? double.infinity) <= 1;
      final matchesPrice =
          !_underTwoHundredThousand ||
          listing.exchangeModes.contains(ExchangeMode.giveAway) ||
          (listing.price != null && listing.price! < 200000);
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
        result.sort(
          (a, b) => (a.point?.campusKm ?? double.infinity).compareTo(
            b.point?.campusKm ?? double.infinity,
          ),
        );
      case ListingSort.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case ListingSort.priceLowToHigh:
      case ListingSort.priceHighToLow:
        int? amount(Listing item) =>
            item.exchangeModes.contains(ExchangeMode.giveAway) ? 0 : item.price;
        result.sort((a, b) {
          final x = amount(a), y = amount(b);
          if (x == y) return b.createdAt.compareTo(a.createdAt);
          if (x == null) return 1;
          if (y == null) return -1;
          return _sort == ListingSort.priceLowToHigh
              ? x.compareTo(y)
              : y.compareTo(x);
        });
      case ListingSort.relevant:
        if (terms.isNotEmpty) {
          int score(Listing item) =>
              terms.where(normalizeSearch(item.title).contains).length;
          result.sort((a, b) => score(b).compareTo(score(a)));
        }
    }
    return result;
  }

  bool isSaved(String listingId) => _savedIds.contains(listingId);

  void _setSaved(String id, bool saved) {
    if (saved) {
      final previous = _savedIds.toList();
      _savedIds
        ..clear()
        ..add(id)
        ..addAll(previous);
    } else {
      _savedIds.remove(id);
    }
    if (!_disposed) notifyListeners();
  }

  // Update the icon immediately. A single writer per listing follows the last tap.
  Future<bool> toggleSaved(String id) {
    final before = isSaved(id);
    if (loading || _disposed || (!before && !_visibleById.containsKey(id))) {
      return Future.value(false);
    }
    final active = _pendingSavedIds[id];
    if (active != null) {
      _setSaved(id, !before);
      return active.future;
    }
    final done = Completer<bool>();
    _pendingSavedIds[id] = done;
    _setSaved(id, !before);
    unawaited(_flushSaved(id, before, done));
    return done.future;
  }

  Future<void> _flushSaved(
    String id,
    bool confirmed,
    Completer<bool> done,
  ) async {
    try {
      while (confirmed != isSaved(id)) {
        final desired = isSaved(id);
        try {
          if (desired) {
            await _documents?.write('savedListings', id, {
              'savedAt': FieldValue.serverTimestamp(),
            });
          } else {
            await _documents?.delete('savedListings', id);
          }
        } on TimeoutException {
          // Firestore can still commit a timed-out write. Queue the newer intent.
          if (isSaved(id) == desired) rethrow;
        }
        confirmed = desired;
      }
      final item = listingById(id);
      if (confirmed && item != null && _eligible(item)) {
        unawaited(
          _record(Activity(Signal.save, id, item.category, '', DateTime.now())),
        );
      }
      done.complete(true);
    } catch (_) {
      _pendingSavedIds.remove(id);
      _setSaved(id, confirmed);
      done.complete(false);
      return;
    }
    _pendingSavedIds.remove(id);
  }

  void setQuery(String value, {bool addToHistory = false}) {
    if (value.trim().isNotEmpty) requireCatalog();
    _searchCount = pageSize;
    _query = value;
    if (personalized && addToHistory && value.trim().isNotEmpty) {
      final term = normalizeSearch(String.fromCharCodes(value.runes.take(120)));
      if (term.isNotEmpty) {
        final matches = filteredListings.map((i) => i.category).toSet();
        final category = matches.length == 1 ? matches.first : '';
        unawaited(
          _record(
            Activity(Signal.search, term, category, term, DateTime.now()),
          ),
        );
      }
      _searchHistory.remove(value.trim());
      _searchHistory.insert(0, value.trim());
      if (_searchHistory.length > 5) _searchHistory.removeLast();
    }
    notifyListeners();
  }

  void setCategory(String value) {
    if (value != 'Tất cả') requireCatalog();
    _searchCount = pageSize;
    _selectedCategory = value;
    notifyListeners();
  }

  void toggleWithinOneKm() {
    _searchCount = pageSize;
    requireCatalog();
    _withinOneKm = !_withinOneKm;
    notifyListeners();
  }

  void toggleUnderTwoHundredThousand() {
    _searchCount = pageSize;
    requireCatalog();
    _underTwoHundredThousand = !_underTwoHundredThousand;
    notifyListeners();
  }

  void toggleGoodCondition() {
    _searchCount = pageSize;
    requireCatalog();
    _goodCondition = !_goodCondition;
    notifyListeners();
  }

  void setSort(ListingSort value) {
    requireCatalog();
    _searchCount = pageSize;
    _sort = value;
    notifyListeners();
  }

  void clearSearch() {
    _searchCount = pageSize;
    _query = '';
    notifyListeners();
  }

  void resetSearchAndFilters() {
    _mode = null;
    _selectedCategory = 'Tất cả';
    _searchCount = pageSize;
    _query = '';
    _withinOneKm = false;
    _underTwoHundredThousand = false;
    _goodCondition = false;
    _sort = _owned == null ? ListingSort.relevant : ListingSort.newest;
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

  List<Listing> listingsBySeller(String sellerId) => listings
      .where(
        (listing) =>
            listing.seller.id == sellerId &&
            listing.status == ListingStatus.active,
      )
      .toList(growable: false);
}
