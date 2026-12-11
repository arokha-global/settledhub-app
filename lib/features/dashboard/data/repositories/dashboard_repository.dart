import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/dashboard_models.dart';
import '../models/overview_models.dart';

/// Signed-in data for the dashboard: own listings, saved count, notifications.
class DashboardRepository {
  DashboardRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<List<MyListing>> myListings() async {
    final body = await _api.get(ApiEndpoints.myListings);
    return J.maps(J.unwrap(body)).map(MyListing.fromJson).toList();
  }

  /// Website "Mark Sold/Filled" and "Deactivate": accommodation only.
  Future<void> setAccommodationStatus(String id, String status) =>
      _api.patch(ApiEndpoints.accommodationById(id), data: {'approvalStatus': status});

  Future<void> deleteListing(MyListing l) => switch (l.module) {
    ListingModule.accommodation => _api.delete(ApiEndpoints.accommodationById(l.id)),
    ListingModule.events => _api.delete(ApiEndpoints.eventById(l.id)),
    _ => throw UnsupportedError('No delete endpoint for ${l.listingType}'),
  };

  Future<int> savedCount() async => J.list(J.unwrap(await _api.get(ApiEndpoints.mySaved))).length;

  Future<List<AppNotification>> notifications() async {
    final body = await _api.get(ApiEndpoints.notifications, query: {'limit': 50});
    return J.maps(J.unwrap(body)).map(AppNotification.fromJson).toList();
  }

  Future<DashboardOverview> overview() async =>
      DashboardOverview.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.dashboardOverview))));

  Future<int> unreadCount() async =>
      J.integer(J.map(J.unwrap(await _api.get(ApiEndpoints.notificationsUnread)))['count']);

  Future<void> markRead(String id) => _api.patch(ApiEndpoints.notificationRead(id));

  Future<void> markAllRead() => _api.patch(ApiEndpoints.notificationsReadAll);
}
