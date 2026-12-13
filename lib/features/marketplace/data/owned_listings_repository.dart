import '../../../core/photo_uploader.dart';
import '../../account/data/account_documents.dart';
import '../domain/marketplace_models.dart';

class OwnedListingsRepository {
  OwnedListingsRepository(
    this.uid,
    this.documents, {
    this.uploader = const PhotoUploader(),
  });
  final PhotoUploader uploader;
  final _pendingUrls = <(String, String), String>{};

  final String uid;
  final AccountDocuments documents;

  Future<List<Listing>> load(Seller seller) async {
    final rows = await documents.read('ownedListings');
    return rows.map((data) {
      final detail = data['conditionDetail'] as Map<String, dynamic>;
      return Listing(
        id: data['id'] as String,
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
        seller: seller,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          data['createdAt'] as int,
        ),
        status: ListingStatus.values.byName(data['status'] as String),
        featured: true,
        conditionDetail: ListingConditionDetail(
          functionality: detail['functionality'] as String,
          appearance: detail['appearance'] as String,
          accessories: detail['accessories'] as String,
          cleanliness: detail['cleanliness'] as String,
          score: detail['score'] as int,
        ),
      );
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<Listing> save(Listing listing) async {
    final urls = <String>[];
    for (final image in listing.imageUrls) {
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
      );
      urls.add(url);
    }
    final saved = listing.copyWith(imageUrls: urls);
    final detail = saved.conditionDetail;
    await documents.write('ownedListings', saved.id, {
      'ownerId': uid,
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

  Future<void> delete(String id) => documents.delete('ownedListings', id);
}
