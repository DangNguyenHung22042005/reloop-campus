import '../../marketplace/domain/marketplace_models.dart';

class CreateListingDraft {
  ExchangeMode mode = ExchangeMode.sell;
  String category = 'Sách';
  final List<String> imagePaths = [];
  String title = '';
  int? price;
  ItemCondition condition = ItemCondition.good;
  String description = '';
  String location = 'Thư viện trung tâm';
  final Set<String> availability = {'08:00 – 10:00'};

  String get conditionLabel => switch (condition) {
    ItemCondition.newItem => 'Mới',
    ItemCondition.likeNew => 'Như mới',
    ItemCondition.good => 'Tình trạng tốt',
    ItemCondition.used => 'Đã qua sử dụng',
  };

  bool get needsPrice => mode == ExchangeMode.sell;

  void reset() {
    mode = ExchangeMode.sell;
    category = 'Sách';
    imagePaths.clear();
    title = '';
    price = null;
    condition = ItemCondition.good;
    description = '';
    location = 'Thư viện trung tâm';
    availability
      ..clear()
      ..add('08:00 – 10:00');
  }
}
