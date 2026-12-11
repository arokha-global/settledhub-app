import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json.dart';
import 'onboarding_models.dart';

class OnboardingRepository {
  OnboardingRepository([ApiClient? api]) : _api = api;

  final ApiClient? _api;

  ApiClient get _client => _api ?? ApiClient.instance;

  Future<OnboardingProfile> fetch() async =>
      OnboardingProfile.fromJson(J.map(J.unwrap(await _client.get(ApiEndpoints.me))));

  Future<OnboardingProfile> save(Map<String, dynamic> payload) async =>
      OnboardingProfile.fromJson(J.map(J.unwrap(await _client.patch(ApiEndpoints.onboarding, data: payload))));
}
