import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../../../saved/data/repositories/saved_repository.dart';
import '../models/accommodation_model.dart';
import '../models/partner_home.dart';

/// Enquiry form fields (schemas/accommodation-enquiry.schema.ts).
class EnquiryRequest {
  const EnquiryRequest({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.moveInDate,
    this.message,
  });

  final String fullName;
  final String email;
  final String phone;
  final DateTime moveInDate;
  final String? message;

  Map<String, dynamic> toJson() => {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'moveInDate': DateTime.utc(moveInDate.year, moveInDate.month, moveInDate.day).toIso8601String(),
        if (message != null && message!.trim().isNotEmpty) 'message': message!.trim(),
      };
}

class AccommodationRepository {
  AccommodationRepository([ApiClient? api, SavedRepository? saved])
      : _api = api ?? ApiClient.instance,
        _saved = saved ?? SavedRepository(api);

  final ApiClient _api;
  final SavedRepository _saved;

  Future<Paged<Accommodation>> list({
    AccommodationFilters filters = const AccommodationFilters(),
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final body = await _api.get(
      ApiEndpoints.accommodation,
      query: {...filters.toQuery(), 'page': page, 'limit': limit},
    );
    return Paged.fromJson(body, Accommodation.fromJson, page: page, limit: limit);
  }

  Future<Accommodation> byId(String id) async {
    final body = await _api.get(ApiEndpoints.accommodationById(id));
    return Accommodation.fromJson(J.map(J.unwrap(body)));
  }

  /// Page size the website browses partner homes with; the detail lookup must repeat it.
  static const int partnerPageSize = 50;

  /// One page of partner homes for [location], and whether another page may follow.
  Future<({List<PartnerHome> items, bool hasMore})> partnerHomes(String location, {int page = 1}) async {
    final body = await _api.get(
      ApiEndpoints.partnerHomes,
      query: {'location': location, 'limit': partnerPageSize, 'page': page},
    );
    final raw = J.maps(J.unwrap(body));
    final items = raw.map((e) => PartnerHome.fromJson(e, location: location, page: page)).toList();
    return (items: items, hasMore: raw.length >= partnerPageSize);
  }

  Future<PartnerHome> partnerHome(int id, {required String location, int page = 1}) async {
    final body = await _api.get(
      ApiEndpoints.partnerHome(id),
      query: {'location': location, 'limit': partnerPageSize, 'page': page},
    );
    return PartnerHome.fromJson(J.map(J.unwrap(body)), location: location, page: page);
  }

  /// Sends the enquiry to the partner team. Signed-in only.
  Future<void> enquirePartner(PartnerHome home, EnquiryRequest request, {PartnerRoom? room}) => _api.post(
    ApiEndpoints.partnerLeads,
    data: {
      'inventoryId': home.id,
      'propertyName': home.name,
      'locationPlaceName': home.browseLocation,
      if (room != null) ...{'roomTypeId': room.id, 'roomTypeName': room.name},
      'name': request.fullName.trim(),
      'email': request.email.trim(),
      'phone': request.phone.trim(),
      'preferences': {
        'moveInDate': request.toJson()['moveInDate'].toString().substring(0, 10),
        if (request.toJson()['message'] != null) 'message': request.toJson()['message'],
      },
    },
  );

  /// Signed-in only (JwtAuthGuard).
  Future<void> enquire(String id, EnquiryRequest request) =>
      _api.post(ApiEndpoints.accommodationEnquiry(id), data: request.toJson());

  /// Ids of accommodation the user has saved.
  Future<Set<String>> savedIds() => _saved.ids(SavedType.accommodation);

  /// Saves or un-saves (the backend toggles).
  Future<void> toggleSaved(String id) => _saved.toggle(SavedType.accommodation, id);
}
