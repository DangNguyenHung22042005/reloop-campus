import '../domain/listing_repository.dart';
import '../domain/marketplace_models.dart';

class MockListingRepository implements ListingRepository {
  MockListingRepository();

  static const linh = Seller(
    id: 'seller-linh',
    displayName: 'Linh Nguyễn',
    initials: 'LN',
    university: 'Đại học ABC',
    memberSince: 2025,
    rating: 4.9,
    transactionCount: 18,
    responseRate: 96,
    verified: true,
  );

  static const maya = Seller(
    id: 'seller-maya',
    displayName: 'Maya Chen',
    initials: 'MC',
    university: 'Đại học ABC',
    memberSince: 2024,
    rating: 4.8,
    transactionCount: 24,
    responseRate: 98,
    verified: true,
  );

  late final List<Listing> _listings = [
    Listing(
      id: 'lamp-led',
      title: 'Đèn bàn học LED',
      description: 'Đèn sáng tốt, có 3 mức ánh sáng. Phù hợp học tập ban đêm, kèm dây nguồn chính hãng.',
      imageUrls: const [
        'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?auto=format&fit=crop&w=1200&q=85',
        'https://images.unsplash.com/photo-1534281303472-2bd1a7d8a63e?auto=format&fit=crop&w=1200&q=85',
        'https://images.unsplash.com/photo-1513506003901-1e6a229e2d15?auto=format&fit=crop&w=1200&q=85',
      ],
      price: 100000,
      category: 'Nội thất',
      condition: ItemCondition.good,
      conditionLabel: 'Tình trạng tốt',
      exchangeModes: const [ExchangeMode.sell],
      distanceKm: 0.4,
      location: 'KTX A',
      seller: linh,
      createdAt: DateTime(2026, 10, 25),
      featured: true,
      conditionDetail: const ListingConditionDetail(
        functionality: 'Hoạt động bình thường',
        appearance: 'Một vết xước nhỏ ở chân đế',
        accessories: 'Có dây nguồn chính hãng',
        cleanliness: 'Đã vệ sinh trước khi đăng',
        score: 4,
      ),
    ),
    Listing(
      id: 'ux-books',
      title: 'Bộ giáo trình UX',
      description: 'Bộ giáo trình nhập môn UI/UX, còn sạch đẹp và có ghi chú ở một vài trang.',
      imageUrls: const [
        'https://images.unsplash.com/photo-1524995997946-a1c2e315a42f?auto=format&fit=crop&w=1200&q=85',
        'https://images.unsplash.com/photo-1519682337058-a94d519337bc?auto=format&fit=crop&w=1200&q=85',
      ],
      price: null,
      category: 'Sách',
      condition: ItemCondition.good,
      conditionLabel: 'Tình trạng tốt',
      exchangeModes: const [ExchangeMode.giveAway],
      distanceKm: 0.8,
      location: 'Thư viện trung tâm',
      seller: maya,
      createdAt: DateTime(2026, 10, 29),
      featured: true,
      conditionDetail: const ListingConditionDetail(
        functionality: 'Đủ 4 cuốn trong bộ',
        appearance: 'Bìa có dấu hiệu sử dụng nhẹ',
        accessories: 'Không có phụ kiện',
        cleanliness: 'Đã lau sạch trước khi đăng',
        score: 4,
      ),
    ),
    Listing(
      id: 'ergonomic-chair',
      title: 'Ghế học công thái học',
      description: 'Ghế lưng lưới thoáng khí, có tựa đầu và hỗ trợ thắt lưng. Phù hợp góc học tập nhỏ.',
      imageUrls: const [
        'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?auto=format&fit=crop&w=1200&q=85',
        'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=1200&q=85',
      ],
      price: 650000,
      category: 'Nội thất',
      condition: ItemCondition.likeNew,
      conditionLabel: 'Như mới',
      exchangeModes: const [ExchangeMode.swap, ExchangeMode.sell],
      distanceKm: 0.7,
      location: 'KTX A',
      seller: linh,
      createdAt: DateTime(2026, 11, 1),
      featured: true,
      conditionDetail: const ListingConditionDetail(
        functionality: 'Nâng hạ và ngả lưng bình thường',
        appearance: 'Không có vết rách hoặc móp',
        accessories: 'Đủ tựa đầu và tay vịn',
        cleanliness: 'Đã vệ sinh phần lưới và đệm',
        score: 5,
      ),
    ),
    Listing(
      id: 'lamp-clip',
      title: 'Đèn bàn LED kẹp bàn',
      description:
          'Đèn kẹp gọn, ánh sáng trung tính, phù hợp bàn học ký túc xá.',
      imageUrls: const [
        'https://images.unsplash.com/photo-1534274988757-a28bf1a57c17?auto=format&fit=crop&w=1200&q=85',
      ],
      price: 80000,
      category: 'Nội thất',
      condition: ItemCondition.good,
      conditionLabel: 'Tình trạng tốt',
      exchangeModes: const [ExchangeMode.sell],
      distanceKm: 0.2,
      location: 'KTX A',
      seller: maya,
      createdAt: DateTime(2026, 10, 30),
      conditionDetail: const ListingConditionDetail(
        functionality: 'Hoạt động bình thường',
        appearance: 'Có một vết xước nhỏ',
        accessories: 'Có cáp sạc USB',
        cleanliness: 'Đã vệ sinh',
        score: 4,
      ),
    ),
    Listing(
      id: 'anti-glare-lamp',
      title: 'Đèn học chống cận',
      description: 'Đèn học ba nhiệt độ màu, cổ đèn linh hoạt, dùng tốt cho học buổi tối.',
      imageUrls: const [
        'https://images.unsplash.com/photo-1513506003901-1e6a229e2d15?auto=format&fit=crop&w=1200&q=85',
      ],
      price: 120000,
      category: 'Điện tử',
      condition: ItemCondition.likeNew,
      conditionLabel: 'Như mới',
      exchangeModes: const [ExchangeMode.sell],
      distanceKm: 0.5,
      location: 'Nhà C',
      seller: linh,
      createdAt: DateTime(2026, 10, 28),
      conditionDetail: const ListingConditionDetail(
        functionality: 'Ba chế độ sáng hoạt động tốt',
        appearance: 'Không có vết xước đáng kể',
        accessories: 'Đủ adapter nguồn',
        cleanliness: 'Đã vệ sinh',
        score: 5,
      ),
    ),
    Listing(
      id: 'mini-bike',
      title: 'Xe đạp mini',
      description:
          'Xe đạp nhỏ gọn để đi trong khuôn viên, phanh và lốp còn tốt.',
      imageUrls: const [
        'https://images.unsplash.com/photo-1571068316344-75bc76f77890?auto=format&fit=crop&w=1200&q=85',
      ],
      price: 750000,
      category: 'Di chuyển',
      condition: ItemCondition.good,
      conditionLabel: 'Tình trạng tốt',
      exchangeModes: const [ExchangeMode.sell],
      distanceKm: 1.1,
      location: 'Nhà B',
      seller: maya,
      createdAt: DateTime(2026, 10, 20),
      conditionDetail: const ListingConditionDetail(
        functionality: 'Phanh và truyền động hoạt động tốt',
        appearance: 'Khung có xước nhẹ',
        accessories: 'Có chân chống',
        cleanliness: 'Đã vệ sinh',
        score: 4,
      ),
    ),
  ];

  @override
  List<Listing> getAllListings() => List.unmodifiable(_listings);

  @override
  Listing? getListingById(String id) {
    for (final listing in _listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  @override
  List<Listing> getListingsBySeller(String sellerId) => _listings
      .where((listing) => listing.seller.id == sellerId)
      .toList(growable: false);
}
