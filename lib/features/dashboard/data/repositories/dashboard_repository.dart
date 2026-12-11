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
    final results = await Future.wait([_api.get(ApiEndpoints.myListings), _reviewInfo()]);
    final review = results[1] as Map<String, (String?, bool)>;
    final body = results[0];
    if (review.isNotEmpty) {
      return J.maps(J.unwrap(body)).map(MyListing.fromJson).map((l) {
        final r = review[l.id];
        return r == null ? l : l.copyWith(rejectionReason: r.$1, canResubmit: r.$2);
      }).toList();
    }
    return J.maps(J.unwrap(body)).map(MyListing.fromJson).toList();
  }

  /// Website "Mark Sold/Filled" and "Deactivate": accommodation only.
  /// Rejection reasons and resubmit flags from /v1/dashboard/listings; empty when unavailable.
  Future<Map<String, (String?, bool)>> _reviewInfo() async {
    final out = <String, (String?, bool)>{};
    try {
      for (var page = 1; page <= 10; page++) {
        final body = J.map(await _api.get(ApiEndpoints.dashboardListings, query: {'page': page, 'perPage': 50}));
        for (final row in J.maps(body['data'])) {
          out[J.str(row['id'])] = (J.strOrNull(row['rejectionReason']), J.boolean(row['canResubmit']));
        }
        if (page >= J.integer(J.map(body['meta'])['totalPages'], 1)) break;
      }
    } catch (_) {}
    return out;
  }

  /// Returns the website status the listing moved to (`live` or `pending_review`).
  Future<String> resubmit(MyListing l) async {
    final data = J.map(J.unwrap(await _api.post(ApiEndpoints.resubmitListing(l.listingType.toLowerCase(), l.id))));
    return J.str(data['status'], 'pending_review');
  }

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
