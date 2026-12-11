import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

/// Reports a listing page view (website: useRecordListingView). The server counts
/// accommodation, jobs, marketplace, advisers and stores only through this call.
class ListingViews {
  ListingViews._();

  static final Set<String> _sent = {};

  /// `module` is one of accommodation, jobs, marketplace, advisers, stores. Once per listing per app run.
  static void record(String module, String id, {ApiClient? api}) {
    if (id.isEmpty || !_sent.add('$module:$id')) return;
    (api ?? ApiClient.instance).post(ApiEndpoints.listingViews, data: {'module': module, 'id': id}).catchError((_) {});
  }
}
