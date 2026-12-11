import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/listing_drafts.dart';

typedef PostcodePlace = ({String? city, String? district, String? region});

/// Creating and editing accommodation and marketplace listings, with photo upload.
class PostListingRepository {
  PostListingRepository([ApiClient? api, Dio? postcodes])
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

  static String mimeFor(String name) => switch (name.split('.').last.toLowerCase()) {
    'png' => 'image/png',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };

  /// POST /v1/upload/document (field "file"); returns the public URL.
  Future<String> upload(DraftPhoto photo) async {
    if (photo.isUploaded) return photo.url!;
    final name = photo.name ?? 'photo.jpg';
    final type = DioMediaType.parse(mimeFor(name));
    final file = photo.path != null
        ? await MultipartFile.fromFile(photo.path!, filename: name, contentType: type)
        : MultipartFile.fromBytes(photo.bytes!, filename: name, contentType: type);
    final body = J.map(J.unwrap(await _api.post(ApiEndpoints.uploadDocument, data: FormData.fromMap({'file': file}))));
    final url = J.strOrNull(body['url']);
    if (url == null) throw ApiException('Upload failed. Please try again.');
    return url;
  }

  /// Uploads in order, keeping photos that are already online.
  Future<List<String>> uploadAll(List<DraftPhoto> photos, {void Function(int done, int total)? onProgress}) async {
    final urls = <String>[];
    for (final (i, p) in photos.indexed) {
      urls.add(await upload(p));
      onProgress?.call(i + 1, photos.length);
    }
    return urls;
  }

  Future<AccommodationDraft> loadAccommodation(String id) async =>
      AccommodationDraft.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.accommodationById(id)))));

  Future<MarketplaceDraft> loadMarketplace(String id) async =>
      MarketplaceDraft.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.marketplaceById(id)))));

  Future<void> saveAccommodation(Map<String, dynamic> body, {String? id}) => id == null
      ? _api.post(ApiEndpoints.accommodation, data: body)
      : _api.patch(ApiEndpoints.accommodationById(id), data: body);

  Future<void> saveMarketplace(Map<String, dynamic> body, {String? id}) => id == null
      ? _api.post(ApiEndpoints.marketplace, data: body)
      : _api.patch(ApiEndpoints.marketplaceById(id), data: body);

  /// Website accommodation form lookup: city = admin_district, district = admin_ward,
  /// region = admin_county or region. Null when the postcode is unknown.
  Future<PostcodePlace?> lookupPostcode(String postcode) async {
    try {
      final res = await _postcodes.get('/postcodes/${Uri.encodeComponent(postcode.replaceAll(RegExp(r'\s'), ''))}');
      final r = J.map(J.map(res.data)['result']);
      if (r.isEmpty) return null;
      return (
        city: J.strOrNull(r['admin_district']),
        district: J.strOrNull(r['admin_ward']),
        region: J.strOrNull(r['admin_county']) ?? J.strOrNull(r['region']),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }
}
