import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/blog_post.dart';

class BlogRepository {
  BlogRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  /// The website's blog page size.
  static const int pageSize = 12;

  Future<Paged<BlogPost>> list({BlogFilters filters = const BlogFilters(), int page = 1}) async {
    final body = await _api.get(ApiEndpoints.blogs, query: {...filters.toQuery(), 'page': page, 'limit': pageSize});
    return Paged.fromJson(body, BlogPost.fromJson, page: page, limit: pageSize);
  }

  Future<BlogPost> bySlug(String slug) async =>
      BlogPost.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.blogBySlug(slug)))));

  Future<List<BlogCategory>> categories() async =>
      J.maps(J.unwrap(await _api.get(ApiEndpoints.blogCategories))).map(BlogCategory.fromJson).toList();

  /// Website "Recent Posts" under an article: the 4 most viewed, minus this one, first 3.
  Future<List<BlogPost>> popular({String? exceptSlug}) async {
    final body = await _api.get(ApiEndpoints.blogs, query: {'limit': 4, 'sortBy': 'views', 'sortOrder': 'desc'});
    return Paged.fromJson(body, BlogPost.fromJson).items.where((p) => p.slug != exceptSlug).take(3).toList();
  }
}
