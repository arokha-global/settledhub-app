import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/pickup_request.dart';

/// Airport pickup requests (website: /airport-pickup/request). The postcode
/// lookup uses postcodes.io, as the website does, to fill in the city.
class AirportPickupRepository {
  AirportPickupRepository([ApiClient? api, Dio? postcodes])
    : _api = api ?? ApiClient.instance,
      _postcodes =
          postcodes ??
          Dio(
            BaseOptions(
              baseUrl: 'https://api.postcodes.io',
              connectTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 6),
            ),
          );

  final ApiClient _api;
  final Dio _postcodes;

  /// Sends the request; returns the reference the backend makes ("AP-1A2B3C4D").
  Future<String?> submit(PickupRequest request) async {
    final body = J.map(await _api.post(ApiEndpoints.airportPickupRequests, data: request.toJson()));
    return J.strOrNull(body['requestId']);
  }

  /// City for a UK postcode (admin_district, then parish, then region), or null.
  Future<String?> cityForPostcode(String postcode) async {
    try {
      final res = await _postcodes.get('/postcodes/${Uri.encodeComponent(PickupRules.normalisePostcode(postcode))}');
      final r = J.map(J.map(res.data)['result']);
      return J.strOrNull(r['admin_district']) ?? J.strOrNull(r['parish']) ?? J.strOrNull(r['region']);
    } catch (_) {
      return null;
    }
  }
}
