import 'marketplace_models.dart';

abstract interface class ListingRepository {
  List<Listing> getAllListings();

  Listing? getListingById(String id);

  List<Listing> getListingsBySeller(String sellerId);
}
