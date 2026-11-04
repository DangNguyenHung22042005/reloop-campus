class MockProduct {
  const MockProduct({
    required this.name,
    required this.price,
    required this.distance,
    required this.imageUrl,
    this.badge,
    this.isFree = false,
  });

  final String name;
  final String price;
  final String distance;
  final String imageUrl;
  final String? badge;
  final bool isFree;
}

abstract final class MockProducts {
  static const lamp = MockProduct(
    name: 'Đèn bàn học LED',
    price: '100.000đ',
    distance: '0,4 km',
    badge: 'Đã xác minh',
    imageUrl: 'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?auto=format&fit=crop&w=800&q=80',
  );

  static const books = MockProduct(
    name: 'Bộ giáo trình UX',
    price: 'Miễn phí',
    distance: '0,8 km',
    badge: 'Tặng miễn phí',
    isFree: true,
    imageUrl: 'https://images.unsplash.com/photo-1524995997946-a1c2e315a42f?auto=format&fit=crop&w=800&q=80',
  );

  static const chair = MockProduct(
    name: 'Ghế học công thái học',
    price: 'Đổi hoặc bán',
    distance: 'KTX A',
    imageUrl: 'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?auto=format&fit=crop&w=800&q=80',
  );

  static const lampClip = MockProduct(
    name: 'Đèn bàn LED kẹp bàn',
    price: '80.000đ',
    distance: '0,2 km · Đã xác minh',
    imageUrl: 'https://images.unsplash.com/photo-1534274988757-a28bf1a57c17?auto=format&fit=crop&w=800&q=80',
  );

  static const readingLamp = MockProduct(
    name: 'Đèn học chống cận',
    price: '120.000đ',
    distance: '0,5 km · Đã xác minh',
    imageUrl: 'https://images.unsplash.com/photo-1513506003901-1e6a229e2d15?auto=format&fit=crop&w=800&q=80',
  );

  static const minimalLamp = MockProduct(
    name: 'Đèn bàn tối giản',
    price: 'Tặng miễn phí',
    distance: '0,7 km · Đã xác minh',
    isFree: true,
    imageUrl: 'https://images.unsplash.com/photo-1509422007420-a57adfdf7e18?auto=format&fit=crop&w=800&q=80',
  );
}
