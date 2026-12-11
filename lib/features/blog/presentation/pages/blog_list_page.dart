import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../../../shared/widgets/paged_browse_view.dart';
import '../../data/models/blog_post.dart';
import '../../data/repositories/blog_repository.dart';
import '../cubit/blog_list_cubit.dart';

/// Blog (website: /blog and /blog/category/:slug). Public.
class BlogListPage extends StatefulWidget {
  const BlogListPage({super.key, this.categorySlug, this.cubit, this.repository});

  final String? categorySlug;
  final BlogListCubit? cubit;
  final BlogRepository? repository;

  @override
  State<BlogListPage> createState() => _BlogListPageState();
}

class _BlogListPageState extends State<BlogListPage> {
  late final BlogRepository _repo = widget.repository ?? BlogRepository();
  List<BlogCategory> _categories = const [];

  @override
  void initState() {
    super.initState();
    _repo.categories().then((c) {
      if (mounted) setState(() => _categories = c);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PagedListCubit<BlogPost, BlogFilters>>(
      create: (_) => (widget.cubit ?? BlogListCubit(repository: _repo, categorySlug: widget.categorySlug))..load(),
      child: Builder(
        builder: (context) {
          final c = context.read<PagedListCubit<BlogPost, BlogFilters>>() as BlogListCubit;
          return Scaffold(
            appBar: AppBar(title: const Text('Blog')),
            body: PagedBrowseView<BlogPost, BlogFilters>(
              searchHint: 'Search articles…',
              onSearch: c.search,
              noun: ('article', 'articles'),
              chips: [const BrowseChip(null, 'All'), for (final cat in _categories) BrowseChip(cat.slug, cat.name)],
              selectedChip: (f) => f.categorySlug,
              onChip: c.setCategory,
              isFiltered: (f) => f.categorySlug != null || f.search.isNotEmpty,
              onClearFilters: () => c.applyFilters(const BlogFilters()),
              emptyIcon: Icons.article_outlined,
              emptyTitle: 'No posts found',
              emptyMessage: 'No posts in this category yet — check back soon.',
              itemBuilder: (context, p) => BlogPostCard(post: p),
            ),
          );
        },
      ),
    );
  }
}

class BlogPostCard extends StatelessWidget {
  const BlogPostCard({super.key, required this.post});
  final BlogPost post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final img = post.cardImage;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(RouteNames.blogPostPath(post.slug), extra: post),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: img == null
                  ? ColoredBox(
                      color: context.colors.primaryLight,
                      child: Icon(Icons.article_outlined, size: 40, color: context.colors.primary),
                    )
                  : CachedNetworkImage(
                      imageUrl: img,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => ColoredBox(color: context.colors.primaryLight),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (post.categoryLabel != 'Uncategorized')
                    Text(
                      post.categoryLabel,
                      style: theme.textTheme.labelMedium?.copyWith(color: context.colors.primary),
                    ),
                  const SizedBox(height: 4),
                  Text(post.heading, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (post.summary.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(post.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    [post.author, post.cardDate].where((s) => s.isNotEmpty).join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
