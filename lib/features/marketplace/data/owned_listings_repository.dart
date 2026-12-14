import '../../campus/campus_point.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/photo_uploader.dart';
import '../../account/data/account_documents.dart';
import '../domain/marketplace_models.dart';
import 'cover_palette.dart';

class OwnedListingsRepository {
  OwnedListingsRepository(
    this.uid,
    this.documents, {
    this.detectTone = CoverPalette.detect,
    this.uploader = const PhotoUploader(),
  });
  final PhotoUploader uploader;
  final Future<CoverTone?> Function(String) detectTone;
  final _pendingUrls = <(String, String), String>{};

  final String uid;
  final AccountDocuments documents;

  Future<List<Listing>> load(Seller seller) async {
    final rows = await documents.read('ownedListings');
    return rows
        .where((row) => row['status'] != 'deleted')
        .map((row) => _decode(row, seller))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Stream<List<Listing>> mine(Seller seller) => documents.watchMine().map(
    (rows) => rows
        .where((r) => r['status'] != 'deleted')
        .map((r) => _decode(r, seller))
        .toList(),
  );

  Stream<({List<Listing> items, bool more})> watchOthers(int limit) =>
      documents.watchPublished(limit + 1).asyncMap((rows) async {
        final sellers = <String, Future<Seller>>{};
        final result = <Listing>[];
        final others = rows
            .take(limit)
            .where((r) => r['ownerId'] != uid && r['status'] == 'active');
        for (final row in others) {
          final id = row['ownerId'] as String;
          sellers.putIfAbsent(id, () => _seller(id));
        }
        for (final row in others) {
          result.add(_decode(row, await sellers[row['ownerId']]!));
        }
        return (items: result, more: rows.length > limit);
      });

  Future<Seller> _seller(String id) async {
    Map<String, dynamic> profile = {};
    try {
      profile = await documents.publicSeller(id);
    } on Exception {
      // A missing public profile must not expose private account fields.
    }
    final name = profile['displayName'] as String? ?? 'Thành viên ReLoop';
    return Seller(
      id: id,
      displayName: name,
      initials: name.isEmpty ? 'R' : name.substring(0, 1),
      university: profile['university'] as String? ?? '',
      avatarUrl: profile['avatarUrl'] as String? ?? '',
      verified: profile['studentVerified'] == true,
      memberSince: DateTime.now().year,
      rating: 0,
      transactionCount: 0,
      responseRate: 0,
    );
  }

  Listing _decode(Map<String, dynamic> data, Seller seller) {
    final detail = data['conditionDetail'] as Map<String, dynamic>;
    return Listing(
      id: data['id'] as String,
      cardColor: CoverTone.parse(data['cardColor'] as String?)?.hex,
      hold: data['hold'] as String?,
      published: data['published'] == true,
      swapFor: data['swapFor'] as String? ?? '',
      loanPeriod: data['loanPeriod'] as String? ?? '',
      returnTerms: data['returnTerms'] as String? ?? '',
      availability: List<String>.from(data['availability'] as List? ?? []),
      title: data['title'] as String,
      description: data['description'] as String,
      imageUrls: List<String>.from(data['imageUrls'] as List),
      price: data['price'] as int?,
      category: data['category'] as String,
      condition: ItemCondition.values.byName(data['condition'] as String),
      conditionLabel: data['conditionLabel'] as String,
      exchangeModes: (data['exchangeModes'] as List)
          .map((mode) => ExchangeMode.values.byName(mode as String))
          .toList(),
      distanceKm: (data['distanceKm'] as num).toDouble(),
      location: data['location'] as String,
      point: CampusPoint.decode(data['campusPoint'], data['location']),
      seller: seller,
      createdAt: DateTime.fromMillisecondsSinceEpoch(data['createdAt'] as int),
      moderated: data['status'] == 'moderated',
      status: data['status'] == 'moderated'
          ? ListingStatus.hidden
          : ListingStatus.values.byName(data['status'] as String),
      featured: true,
      conditionDetail: ListingConditionDetail(
        functionality: detail['functionality'] as String,
        appearance: detail['appearance'] as String,
        accessories: detail['accessories'] as String,
        cleanliness: detail['cleanliness'] as String,
        score: detail['score'] as int,
      ),
    );
  }

  Future<Listing> save(Listing listing, {UploadTask? task}) async {
    if (listing.imageUrls.isEmpty || listing.imageUrls.length > 5) {
      throw const PhotoUploadException('Chọn từ 1 đến 5 ảnh.');
    }
    final urls = <String>[];
    for (final image in listing.imageUrls) {
      task?.check();
      task?.progress(urls.length, listing.imageUrls.length);
      if (image.startsWith("assets/") ||
          image.startsWith("https://") ||
          image.startsWith("http://")) {
        urls.add(image);
        continue;
      }
      final key = (listing.id, image);
      final url = _pendingUrls[key] ??= await uploader.upload(
        uid,
        image,
        PhotoKind.listing,
        listingId: listing.id,
        task: task,
      );
      urls.add(url);
    }
    task?.check();
    task?.progress(urls.length, urls.length);
    final tone =
        CoverTone.parse(listing.cardColor) ??
        await detectTone(listing.imageUrls.first)
            .timeout(const Duration(seconds: 5), onTimeout: () => null) ??
        CoverTone.fallback(listing.category);
    task?.check();
    final saved = listing.copyWith(
      cardColor: tone.hex,
      imageUrls: urls,
      published: listing.status == ListingStatus.active,
    );
    final detail = saved.conditionDetail;
    await documents.write('ownedListings', saved.id, {
      'ownerId': uid,
      'published': saved.status == ListingStatus.active,
      'coverUrl': urls.first,
      'cardColor': saved.cardColor,
      'imagePaths': urls.map((url) => Uri.parse(url).path).toList(),
      'swapFor': saved.swapFor,
      'loanPeriod': saved.loanPeriod,
      'returnTerms': saved.returnTerms,
      'availability': saved.availability.isEmpty
          ? ['08:00 – 10:00']
          : saved.availability,
      'updatedAt': FieldValue.serverTimestamp(),
      'title': saved.title,
      'description': saved.description,
      'imageUrls': saved.imageUrls,
      'price': saved.price,
      'category': saved.category,
      'condition': saved.condition.name,
      'conditionLabel': saved.conditionLabel,
      'exchangeModes': saved.exchangeModes.map((mode) => mode.name).toList(),
      'distanceKm': saved.distanceKm,
      'location': saved.location,
      if (saved.point != null) 'campusPoint': saved.point!.data,
      'createdAt': saved.createdAt.millisecondsSinceEpoch,
      'status': saved.status.name,
      'conditionDetail': {
        'functionality': detail.functionality,
        'appearance': detail.appearance,
        'accessories': detail.accessories,
        'cleanliness': detail.cleanliness,
        'score': detail.score,
      },
    });
    _pendingUrls.removeWhere((key, _) => key.$1 == listing.id);
    return saved;
  }

  Future<void> delete(Listing listing) async {
    await documents.write('ownedListings', listing.id, {
      'ownerId': uid,
      'status': 'deleted',
      'published': false,
      'title': listing.title,
      'price': listing.price,
      'createdAt': listing.createdAt.millisecondsSinceEpoch,
      'deletedAt': FieldValue.serverTimestamp(),
    });
    _pendingUrls.removeWhere((key, _) => key.$1 == listing.id);
  }
}
