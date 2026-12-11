import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json.dart';
import 'public_settings.dart';

class SettingsRepository {
  SettingsRepository([ApiClient? api]) : _api = api;

  final ApiClient? _api;

  Future<PublicSettings> fetchPublic() async {
    final body = await (_api ?? ApiClient.instance).get(ApiEndpoints.publicSettings);
    return PublicSettings.fromJson(J.map(J.unwrap(body)));
  }
}
