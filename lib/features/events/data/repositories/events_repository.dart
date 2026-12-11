import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/event_model.dart';

/// Events (website: /events). The website has no RSVP or ticketing: passes are
/// arranged through the organiser's phone, WhatsApp or links.
class EventsRepository {
  EventsRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<Paged<EventItem>> list({
    EventFilters filters = const EventFilters(),
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final body = await _api.get(ApiEndpoints.events, query: {...filters.toQuery(), 'page': page, 'limit': limit});
    return Paged.fromJson(body, EventItem.fromJson, page: page, limit: limit);
  }

  Future<EventItem> byId(String id) async =>
      EventItem.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.eventById(id)))));

  /// Up to three other upcoming events in [category] (website "Related Events").
  Future<List<EventItem>> related(EventItem event) async {
    if (event.category == null) return const [];
    final body = await _api.get(ApiEndpoints.events, query: {'limit': 4, 'category': event.category});
    return Paged.fromJson(body, EventItem.fromJson).items.where((e) => e.id != event.id).take(3).toList();
  }
}
