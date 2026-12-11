import '../../../../core/network/json.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../data/models/blog_post.dart';
import '../../data/repositories/blog_repository.dart';

class BlogListCubit extends PagedListCubit<BlogPost, BlogFilters> {
  BlogListCubit({BlogRepository? repository, String? categorySlug})
    : _repository = repository ?? BlogRepository(),
      super(BlogFilters(categorySlug: categorySlug));

  final BlogRepository _repository;

  @override
  Future<Paged<BlogPost>> fetch(BlogFilters filters, int page) => _repository.list(filters: filters, page: page);

  @override
  String idOf(BlogPost item) => item.slug;

  void search(String text) => load(filters: state.filters.copyWith(search: text.trim()));

  void setCategory(String? slug) => load(
    filters: state.filters.copyWith(categorySlug: slug, clearCategory: slug == null),
  );
}
