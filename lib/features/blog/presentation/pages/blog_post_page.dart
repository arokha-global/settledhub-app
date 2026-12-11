import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../data/models/blog_post.dart';
import '../../data/repositories/blog_repository.dart';
import '../widgets/safe_html.dart';
import 'blog_list_page.dart';

/// One article (website: /blog/:slug).
class BlogPostPage extends StatefulWidget {
  const BlogPostPage({super.key, required this.slug, this.preview, this.repository});

  final String slug;
  final BlogPost? preview;
  final BlogRepository? repository;

  @override
  State<BlogPostPage> createState() => _BlogPostPageState();
}

class _BlogPostPageState extends State<BlogPostPage> {
  late final BlogRepository _repo = widget.repository ?? BlogRepository();
  BlogPost? _post;
  bool _full = false;
  bool _loading = true;
  String? _error;
  List<BlogPost> _popular = const [];

  @override
  void initState() {
    super.initState();
    _post = widget.preview;
    _load();
    _repo.popular(exceptSlug: widget.slug).then((p) {
      if (mounted) setState(() => _popular = p);
    }, onError: (_) {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _repo.bySlug(widget.slug);
      if (mounted) {
        setState(() {
          _post = p;
          _full = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _url => '${AppConfig.websiteUrl}/blog/${Uri.encodeComponent(widget.slug)}';

  @override
  Widget build(BuildContext context) {
    final p = _post;
    if (p == null) {
      return DetailLoadingScaffold(loading: _loading, error: _error, onRetry: _load, notFound: 'Blog not found');
    }
    final theme = Theme.of(context);
    final hero = p.heroImage;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Share article',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => shareLink(p.heading, _url),
          ),
          IconButton(
            tooltip: 'Open on website',
            icon: const Icon(Icons.open_in_browser),
            onPressed: () => openExternal(context, Uri.parse(_url)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (hero != null)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: CachedNetworkImage(
                  imageUrl: hero,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => ColoredBox(color: context.colors.primaryLight),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p.categoryLabel != 'Uncategorized')
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        label: Text(p.categoryLabel),
                        onPressed: p.categorySlug == null
                            ? null
                            : () => context.push(RouteNames.blogCategoryPath(p.categorySlug!)),
                      ),
                    ),
                  Semantics(header: true, child: Text(p.heading, style: theme.textTheme.headlineSmall)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: context.colors.primaryLight,
                        child: Text(
                          p.authorInitials,
                          style: TextStyle(fontSize: 12, color: context.colors.primary),
                          semanticsLabel: '',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          [
                            p.author,
                            p.articleDate,
                            if (p.views != null) '${p.views} views',
                          ].where((s) => s.isNotEmpty).join(' · '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!_full && _loading)
                    const LinearProgressIndicator()
                  else if (!_full && _error != null)
                    InfoNotice(title: 'Could not load the article', points: [_error!])
                  else if (p.sections.isEmpty)
                    Text(p.summary.isEmpty ? 'No content available.' : p.summary)
                  else
                    for (final s in p.sections) ...[
                      if (s.heading.isNotEmpty) SectionTitle(s.heading),
                      if (s.subHeading != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(s.subHeading!, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                        ),
                      if (s.image != null && SafeHtmlParser().safeLink(s.image) != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: SafeHtmlParser().safeLink(s.image).toString(),
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      SafeHtml(s.html),
                    ],
                  if (p.faqs.isNotEmpty) ...[
                    const SectionTitle('Frequently Asked Questions'),
                    for (final f in p.faqs)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(f.question),
                        childrenPadding: const EdgeInsets.only(bottom: 12),
                        children: [Align(alignment: Alignment.centerLeft, child: Text(f.answer))],
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(child: Text('Recent Posts', style: theme.textTheme.titleLarge)),
                  TextButton(onPressed: () => context.push(RouteNames.blog), child: const Text('View All')),
                ],
              ),
            ),
            if (_popular.isEmpty)
              const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 24), child: Text('No other posts yet.'))
            else
              for (final r in _popular) BlogPostCard(post: r),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
