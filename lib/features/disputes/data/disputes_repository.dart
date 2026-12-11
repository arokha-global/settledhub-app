import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json.dart';
import 'disputes_models.dart';

/// `/v1/disputes` for the signed-in user (backend qa branch).
class DisputesRepository {
  DisputesRepository([ApiClient? api]) : _api = api;

  final ApiClient? _api;

  ApiClient get _client => _api ?? ApiClient.instance;

  Future<Dispute> create({
    required DisputeSubject subject,
    required DisputeReason reason,
    required String description,
    List<DisputeEvidence> evidence = const [],
  }) async => Dispute.fromJson(
    J.map(
      J.unwrap(
        await _client.post(
          ApiEndpoints.disputes,
          data: {
            'type': subject.type.key,
            'subjectId': subject.subjectId,
            'subjectModule': ?subject.subjectModule,
            'subjectLabel': ?subject.subjectLabel,
            'reason': reason.key,
            'description': description.trim(),
            if (evidence.isNotEmpty) 'evidence': [for (final e in evidence) e.toJson()],
          },
        ),
      ),
    ),
  );

  /// Newest first; returns the cases and whether more pages exist.
  Future<(List<Dispute>, bool)> mine({int page = 1}) async {
    final body = J.map(await _client.get(ApiEndpoints.disputes, query: {'page': page, 'perPage': 20}));
    return (
      J.maps(body['data']).map(Dispute.fromJson).toList(),
      page < J.integer(J.map(body['meta'])['totalPages'], 1),
    );
  }

  Future<Dispute> get(String id) async =>
      Dispute.fromJson(J.map(J.unwrap(await _client.get(ApiEndpoints.dispute(id)))));

  Future<Dispute> comment(String id, String message) async => Dispute.fromJson(
    J.map(J.unwrap(await _client.post(ApiEndpoints.disputeComments(id), data: {'message': message.trim()}))),
  );

  /// Private upload (only the owner and admins can open it); returns the file's URL.
  Future<String> uploadEvidence({required String name, String? path, List<int>? bytes}) async {
    final file = path != null
        ? await MultipartFile.fromFile(path, filename: name)
        : MultipartFile.fromBytes(bytes ?? const [], filename: name);
    final body = J.map(
      J.unwrap(
        await _client.post(
          ApiEndpoints.uploadDocument,
          data: FormData.fromMap({'file': file}),
          query: {'visibility': 'private'},
        ),
      ),
    );
    final url = J.strOrNull(body['url']);
    if (url == null) throw ApiException('Upload failed');
    return url;
  }
}
