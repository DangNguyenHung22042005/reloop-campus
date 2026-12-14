import '../../campus/campus_point.dart';
import '../../marketplace/domain/marketplace_models.dart';

class CreateListingDraft {
  ExchangeMode mode = ExchangeMode.sell;
  String category = 'Sách';
  final List<String> imagePaths = [];
  String swapFor = '', loanPeriod = '', returnTerms = '';
  void movePhoto(int from, int to) {
    final image = imagePaths.removeAt(from);
    imagePaths.insert(to, image);
  }

  String title = '';
  int? price;
  ItemCondition condition = ItemCondition.good;
  String description = '';
  String location = CampusPoint.c.label;
  final Set<String> availability = {'08:00 – 10:00'};

  void loadFrom(Listing listing) {
    mode = listing.exchangeModes.first;
    category = listing.category;
    imagePaths
      ..clear()
      ..addAll(listing.imageUrls);
    swapFor = listing.swapFor;
    loanPeriod = listing.loanPeriod;
    returnTerms = listing.returnTerms;
    if (listing.availability.isNotEmpty) {
      availability
        ..clear()
        ..addAll(listing.availability);
    }
    title = listing.title;
    price = listing.price;
    condition = listing.condition;
    description = listing.description;
    location = listing.location;
  }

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
    swapFor = loanPeriod = returnTerms = '';
    imagePaths.clear();
    title = '';
    price = null;
    condition = ItemCondition.good;
    description = '';
    location = CampusPoint.c.label;
    availability
      ..clear()
      ..add('08:00 – 10:00');
  }
}
