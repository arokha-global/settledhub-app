import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/network/json.dart';
import 'package:settledhub_app/features/blog/data/models/blog_post.dart';
import 'package:settledhub_app/features/blog/data/repositories/blog_repository.dart';
import 'package:settledhub_app/features/blog/presentation/cubit/blog_list_cubit.dart';
import 'package:settledhub_app/features/blog/presentation/widgets/safe_html.dart';

class _MockRepo extends Mock implements BlogRepository {}

List<TextBlock> _text(List<HtmlBlock> b) => b.whereType<TextBlock>().toList();

void main() {
  setUpAll(() => registerFallbackValue(const BlogFilters()));

  group('BlogPost parsing', () {
    test('tolerates missing fields', () {
      final p = BlogPost.fromJson({'slug': 'x'});
      expect(p.heading, 'Untitled');
      expect(p.categoryLabel, 'Uncategorized');
      expect(p.sections, isEmpty);
      expect(p.views, isNull);
      expect(p.authorInitials, '?');
      expect(p.cardDate, '');
    });

    test('drops inactive sections and FAQs and sorts by order', () {
      final p = BlogPost.fromJson({
        'blogId': 'b1',
        'slug': 'renting-in-london',
        'heading': 'Renting in London',
        'author': 'Asha Mary Rao',
        'categoryName': 'Housing',
        'publishedAt': '2026-05-27T10:00:00.000Z',
        'views': 41,
        'contentSections': [
          {'heading': 'Second', 'content': '<p>b</p>', 'order': 2},
          {'heading': 'Hidden', 'content': '<p>x</p>', 'order': 0, 'isActive': false},
          {'heading': 'First', 'content': '<p>a</p>', 'order': 1},
        ],
        'faqs': [
          {'question': 'Q2', 'answer': 'A2', 'order': 2},
          {'question': 'Q1', 'answer': 'A1', 'order': 1},
          {'question': 'Off', 'answer': 'x', 'order': 0, 'isActive': false},
        ],
      });
      expect(p.id, 'b1');
      expect(p.sections.map((s) => s.heading), ['First', 'Second']);
      expect(p.faqs.map((f) => f.question), ['Q1', 'Q2']);
      expect(p.authorInitials, 'AR');
      expect(p.categoryLabel, 'Housing');
      expect(p.cardDate, 'May 27, 2026');
      expect(p.articleDate, '27 May 2026');
      expect(p.views, 41);
    });

    test('list query matches the website', () {
      expect(const BlogFilters().toQuery(), {'sortBy': 'publishedAt', 'sortOrder': 'desc'});
      expect(const BlogFilters(categorySlug: 'housing', search: ' rent ').toQuery(), {
        'sortBy': 'publishedAt',
        'sortOrder': 'desc',
        'categorySlug': 'housing',
        'search': 'rent',
      });
      expect(const BlogFilters(categorySlug: 'x').copyWith(clearCategory: true).categorySlug, isNull);
    });

    test('blog is public and slugs are encoded', () {
      expect(RouteNames.isPublicPath('/blog/some-post'), isTrue);
      expect(RouteNames.blogPostPath('a b'), '/blog/a%20b');
    });
  });

  group('SafeHtmlParser', () {
    final parser = SafeHtmlParser(base: Uri.parse('https://settledhub.com'));

    test('drops scripts, styles, iframes and event handlers', () {
      final blocks = parser.parse(
        '<p onclick="steal()">Hello <script>alert(1)</script><b>world</b></p>'
        '<style>p{}</style><iframe src="https://evil.test"></iframe><form><input value="x"></form>',
      );
      final t = _text(blocks);
      expect(t, hasLength(1));
      expect(t.single.plainText, 'Hello world');
      expect(t.single.runs.last.bold, isTrue);
    });

    test('keeps only safe link schemes and resolves site links', () {
      expect(parser.safeLink('javascript:alert(1)'), isNull);
      expect(parser.safeLink('JaVaScRiPt:alert(1)'), isNull);
      expect(parser.safeLink('data:text/html,hi'), isNull);
      expect(parser.safeLink('//evil.test/x'), isNull);
      expect(parser.safeLink('#top'), isNull);
      expect(parser.safeLink('/jobs').toString(), 'https://settledhub.com/jobs');
      expect(parser.safeLink('mailto:a@b.com')?.scheme, 'mailto');
      final runs = _text(
        parser.parse('<p><a href="javascript:x()">bad</a> <a href="https://gov.uk">good</a></p>'),
      ).single.runs;
      expect(runs.firstWhere((r) => r.text == 'bad').href, isNull);
      expect(runs.firstWhere((r) => r.text == 'good').href.toString(), 'https://gov.uk');
    });

    test('headings, lists, quotes, rules and images', () {
      final blocks = parser.parse(
        '<h2>Title</h2><ul><li>One</li><li>Two<ul><li>Inner</li></ul></li></ul>'
        '<ol><li>First</li></ol><blockquote>Said</blockquote><hr>'
        '<img src="https://cdn.test/a.png" alt="A"><img src="javascript:x">',
      );
      final t = _text(blocks);
      expect(t.first.kind, BlockKind.heading1);
      final items = t.where((b) => b.kind == BlockKind.listItem).toList();
      expect(items.map((b) => (b.plainText, b.marker, b.indent)), [
        ('One', '•', 1),
        ('Two', '•', 1),
        ('Inner', '•', 2),
        ('First', '1.', 1),
      ]);
      expect(t.last.kind, BlockKind.quote);
      expect(blocks.whereType<RuleBlock>(), hasLength(1));
      expect(blocks.whereType<ImageBlock>().map((i) => i.url.toString()), ['https://cdn.test/a.png']);
    });

    test('collapses whitespace and keeps line breaks', () {
      final t = _text(parser.parse('<p>  a\n   b<br>c  </p><p>   </p>'));
      expect(t, hasLength(1));
      expect(t.single.plainText, 'a b\nc');
    });
  });

  testWidgets('SafeHtml renders text without a WebView', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SafeHtml('<h3>Tips</h3><p>Open a <a href="https://x.test">bank</a> account</p>')),
      ),
    );
    expect(find.text('Tips'), findsOneWidget);
    expect(find.textContaining('Open a bank account', findRichText: true), findsOneWidget);
  });

  group('BlogListCubit', () {
    test('loads, pages by slug and filters by category', () async {
      final repo = _MockRepo();
      when(
        () => repo.list(
          filters: any(named: 'filters'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((inv) async {
        final page = inv.namedArguments[#page] as int;
        return Paged(
          items: [
            BlogPost.fromJson({'slug': 'p$page', 'heading': 'Post $page'}),
          ],
          total: 2,
          page: page,
          limit: 1,
        );
      });
      final cubit = BlogListCubit(repository: repo, categorySlug: 'housing');
      await cubit.load();
      expect(cubit.state.items.map((p) => p.slug), ['p1']);
      expect(cubit.state.hasMore, isTrue);
      await cubit.loadMore();
      expect(cubit.state.items.map((p) => p.slug), ['p1', 'p2']);
      final first = verify(() => repo.list(filters: captureAny(named: 'filters'), page: 1)).captured.first;
      expect((first as BlogFilters).categorySlug, 'housing');
      cubit.setCategory(null);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.filters.categorySlug, isNull);
      await cubit.close();
    });
  });
}
