import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/local_store.dart';

/// Local stores (website: /local-stores). Stores are curated by admins; the
/// public API is read-only.
class LocalStoresRepository {
  LocalStoresRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<Paged<LocalStore>> list({
    StoreFilters filters = const StoreFilters(),
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final body = await _api.get(ApiEndpoints.localStores, query: {...filters.toQuery(), 'page': page, 'limit': limit});
    return Paged.fromJson(body, LocalStore.fromJson, page: page, limit: limit);
  }

  Future<LocalStore> bySlug(String slug) async =>
      LocalStore.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.localStoreBySlug(slug)))));
}
