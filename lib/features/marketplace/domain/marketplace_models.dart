import '../../campus/campus_point.dart';

enum ExchangeMode { sell, giveAway, swap, borrow }

enum ItemCondition { newItem, likeNew, good, used }

enum ListingStatus { active, hidden, sold }

class Seller {
  const Seller({
    required this.id,
    required this.displayName,
    required this.initials,
    required this.university,
    required this.memberSince,
    required this.rating,
    required this.transactionCount,
    required this.responseRate,
    required this.verified,
    this.avatarUrl = '',
  });

  final String id;
  final String displayName;
  final String initials;
  final String university;
  final int memberSince;
  final double rating;
  final int transactionCount;
  final int responseRate;
  final bool verified;
  final String avatarUrl;
}

class ListingConditionDetail {
  const ListingConditionDetail({
    required this.functionality,
    required this.appearance,
    required this.accessories,
    required this.cleanliness,
    required this.score,
  });

  final String functionality;
  final String appearance;
  final String accessories;
  final String cleanliness;
  final int score;
}

class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrls,
    required this.price,
    required this.category,
    required this.condition,
    required this.conditionLabel,
    required this.exchangeModes,
    required this.distanceKm,
    required this.location,
    this.point,
    required this.seller,
    required this.createdAt,
    required this.conditionDetail,
    this.cardColor,
    this.hold,
    this.moderated = false,
    this.swapFor = '',
    this.loanPeriod = '',
    this.returnTerms = '',
    this.availability = const [],
    this.published = true,
    this.featured = false,
    this.status = ListingStatus.active,
  });

  final String id;
  final String title;
  final String description;
  final List<String> imageUrls;
  final String? cardColor, hold;
  final int? price;
  final String category;
  final ItemCondition condition;
  final String conditionLabel;
  final List<ExchangeMode> exchangeModes;
  final double distanceKm;
  final String location;
  final CampusPoint? point;
  final Seller seller;
  final DateTime createdAt;
  final ListingConditionDetail conditionDetail;
  final String swapFor, loanPeriod, returnTerms;
  final List<String> availability;
  String get thumbnail => thumbnailFor(imageUrls.firstOrNull ?? '');
  static String thumbnailFor(String url) {
    return url.startsWith('https://res.cloudinary.com/')
        ? url.replaceFirst(
            '/image/upload/',
            '/image/upload/c_limit,w_480,h_480,q_auto,f_auto/',
          )
        : url;
  }

  final bool published, moderated;
  final bool featured;
  final ListingStatus status;

  Listing copyWith({
    String? title,
    String? description,
    List<String>? imageUrls,
    String? cardColor,
    int? price,
    bool clearPrice = false,
    String? category,
    ItemCondition? condition,
    String? conditionLabel,
    List<ExchangeMode>? exchangeModes,
    double? distanceKm,
    String? location,
    ListingConditionDetail? conditionDetail,
    String? swapFor,
    String? loanPeriod,
    String? returnTerms,
    List<String>? availability,
    bool? published,
    bool? featured,
    ListingStatus? status,
  }) => Listing(
    id: id,
    title: title ?? this.title,
    hold: hold,
    moderated: moderated,
    description: description ?? this.description,
    imageUrls: imageUrls ?? this.imageUrls,
    cardColor:
        cardColor ??
        (imageUrls == null ||
                imageUrls.firstOrNull == this.imageUrls.firstOrNull
            ? this.cardColor
            : null),
    price: clearPrice ? null : (price ?? this.price),
    category: category ?? this.category,
    condition: condition ?? this.condition,
    conditionLabel: conditionLabel ?? this.conditionLabel,
    exchangeModes: exchangeModes ?? this.exchangeModes,
    distanceKm: distanceKm ?? this.distanceKm,
    location: location ?? this.location,
    point: location == null ? point : CampusPoint.named(location),
    seller: seller,
    createdAt: createdAt,
    conditionDetail: conditionDetail ?? this.conditionDetail,
    swapFor: swapFor ?? this.swapFor,
    loanPeriod: loanPeriod ?? this.loanPeriod,
    returnTerms: returnTerms ?? this.returnTerms,
    availability: availability ?? this.availability,
    published: published ?? this.published,
    featured: featured ?? this.featured,
    status: status ?? this.status,
  );

  String get formattedPrice {
    if (exchangeModes.contains(ExchangeMode.giveAway) && price == null) {
      return 'Miễn phí';
    }
    if (price == null) return 'Thỏa thuận';
    final digits = price.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return '$bufferđ';
  }

  String get primaryModeLabel => switch (exchangeModes.first) {
    ExchangeMode.sell => 'Bán',
    ExchangeMode.giveAway => 'Tặng',
    ExchangeMode.swap => 'Đổi',
    ExchangeMode.borrow => 'Cho mượn',
  };

  String get statusLabel => moderated
      ? "Bị ẩn bởi quản trị"
      : switch (status) {
          ListingStatus.active => 'Đang hiển thị',
          ListingStatus.hidden => 'Đã ẩn',
          ListingStatus.sold => 'Đã bán / trao đổi',
        };
}

enum ListingSort { relevant, nearest, newest, priceLowToHigh, priceHighToLow }
