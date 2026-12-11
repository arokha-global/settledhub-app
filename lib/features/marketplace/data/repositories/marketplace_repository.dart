import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/marketplace_item.dart';

/// Marketplace (website: /marketplace). Buyers contact sellers directly by
/// phone, WhatsApp or link — POST /v1/marketplace/:id/enquiry is a no-op stub
/// on the backend today, so the app does not use it.
class MarketplaceRepository {
  MarketplaceRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<Paged<MarketplaceItem>> list({
    MarketplaceFilters filters = const MarketplaceFilters(),
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final body = await _api.get(
      ApiEndpoints.marketplace,
      query: {...filters.toQuery(), 'page': page, 'limit': limit},
    );
    return Paged.fromJson(body, MarketplaceItem.fromJson, page: page, limit: limit);
  }

  Future<MarketplaceItem> byId(String id) async =>
      MarketplaceItem.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.marketplaceById(id)))));
}
