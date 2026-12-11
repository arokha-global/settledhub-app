import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/adviser.dart';

/// Adviser directory. The API returns every ACTIVE adviser in one unpaged list; filtering is client-side, as on the website.
class AdvisoryRepository {
  AdvisoryRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<List<Adviser>> list() async {
    final body = await _api.get(ApiEndpoints.advisers);
    return J.maps(J.unwrap(body)).map(Adviser.fromJson).where((a) => a.id.isNotEmpty).toList();
  }

  Future<Adviser> byId(String id) async {
    final body = await _api.get(ApiEndpoints.adviserById(id));
    return Adviser.fromJson(J.map(J.unwrap(body)));
  }

  /// Website: up to 3 others in the same category (and finSubType).
  Future<List<Adviser>> related(Adviser a) async {
    final rows = await list();
    return rows.where((r) => r.id != a.id && r.kind == a.kind).take(3).toList();
  }
}
