import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json.dart';
import '../../dashboard/data/models/dashboard_models.dart';
import 'notifications_models.dart';

/// `/v1/notifications` paging, read state and preferences (backend qa branch).
class NotificationsRepository {
  NotificationsRepository([ApiClient? api]) : _api = api;

  final ApiClient? _api;

  ApiClient get _client => _api ?? ApiClient.instance;

  static const int perPage = 20;

  Future<NotificationsPage> page(int page, NotificationFilter filter) async {
    final body = J.map(
      await _client.get(
        ApiEndpoints.notifications,
        query: {'page': page, 'perPage': perPage, if (filter == NotificationFilter.unread) 'unread': true},
      ),
    );
    final meta = J.map(body['meta']);
    return NotificationsPage(
      J.maps(body['data']).map(AppNotification.fromJson).toList(),
      totalPages: J.integer(meta['totalPages'], 1),
      unreadCount: J.integer(meta['unreadCount']),
      total: J.integer(meta['total']),
    );
  }

  Future<int> unreadCount() async =>
      J.integer(J.map(J.unwrap(await _client.get(ApiEndpoints.notificationsUnread)))['count']);

  Future<void> markRead(String id) => _client.patch(ApiEndpoints.notificationRead(id));

  Future<void> markAllRead() => _client.patch(ApiEndpoints.notificationsReadAll);

  Future<NotificationPrefs> prefs() async =>
      NotificationPrefs.fromJson(J.map(J.unwrap(await _client.get(ApiEndpoints.notificationPrefs))));

  Future<NotificationPrefs> updatePref(NotificationCategory c, NotificationChannel ch, bool value) async =>
      NotificationPrefs.fromJson(
        J.map(
          J.unwrap(
            await _client.patch(
              ApiEndpoints.notificationPrefs,
              data: {
                c.key: {ch.key: value},
              },
            ),
          ),
        ),
      );

  /// Whether notification emails are on (users/me notificationPrefs.emailDigest is not NONE).
  Future<bool> emailsEnabled() async {
    final me = J.map(J.unwrap(await _client.get(ApiEndpoints.me)));
    return J.strOrNull(J.map(me['notificationPrefs'])['emailDigest']) != 'NONE';
  }

  Future<void> setEmailsEnabled(bool enabled) => _client.patch(
    ApiEndpoints.me,
    data: {
      'notificationPrefs': {'emailDigest': enabled ? 'INSTANT' : 'NONE'},
    },
  );
}
