import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/saved_entry.dart';

/// Listing types the backend accepts for saving (users.service VALID_LISTING_TYPES).
enum SavedType {
  accommodation('ACCOMMODATION'),
  job('JOB'),
  marketplace('MARKETPLACE'),
  car('CAR'),
  event('EVENT'),
  store('STORE');

  const SavedType(this.api);
  final String api;
}

/// The signed-in user's saved listings (GET/POST /v1/users/me/saved).
class SavedRepository {
  SavedRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  static final SavedRepository instance = SavedRepository();

  /// Ids saved for [type].
  Future<Set<String>> ids(SavedType type) async {
    final rows = J.maps(J.unwrap(await _api.get(ApiEndpoints.mySaved)));
    return rows.where((r) => J.str(r['listingType']) == type.api).map((r) => J.id(r['listingId'])).toSet();
  }

  /// Everything the user saved, newest first.
  Future<List<SavedEntry>> all() async =>
      J.maps(J.unwrap(await _api.get(ApiEndpoints.mySaved))).map(SavedEntry.fromJson).toList();

  /// Saves or un-saves (the backend toggles).
  Future<void> toggle(SavedType type, String id) =>
      _api.post(ApiEndpoints.mySaved, data: {'listingType': type.api, 'listingId': id});
}
