import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/car_listing.dart';

/// Cars for rent or sale (website: /car-rentals). Like the website, buyers
/// contact the seller by email or phone; POST /v1/car-rentals/:id/enquiry
/// exists but no website screen uses it.
class CarRentalsRepository {
  CarRentalsRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<Paged<CarListing>> list({
    CarFilters filters = const CarFilters(),
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final body = await _api.get(ApiEndpoints.carRentals, query: {...filters.toQuery(), 'page': page, 'limit': limit});
    return Paged.fromJson(body, CarListing.fromJson, page: page, limit: limit);
  }

  Future<CarListing> byId(String id) async =>
      CarListing.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.carRentalById(id)))));
}
