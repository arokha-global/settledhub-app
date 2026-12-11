import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/financial_guide.dart';

/// Website /loans: financial-resources categories and the guidance request form.
class FinancialResourcesRepository {
  FinancialResourcesRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<List<FinancialCategory>> categories() async {
    final body = await _api.get(ApiEndpoints.financialCategories);
    return J.maps(J.unwrap(body)).map(FinancialCategory.fromJson).toList()..sort(
      (a, b) =>
          a.displayOrder != b.displayOrder ? a.displayOrder.compareTo(b.displayOrder) : a.title.compareTo(b.title),
    );
  }

  /// Signed-in only. [contact] is one of [kContactMethods]' keys.
  Future<void> requestGuidance({required String topic, required String message, required String contact}) => _api.post(
    ApiEndpoints.advisorRequests,
    data: {'topic': topic, 'message': message.trim(), 'preferredContactMethod': contact},
  );
}
