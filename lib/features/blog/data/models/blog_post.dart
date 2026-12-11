import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/json.dart';

class BlogSection {
  const BlogSection({required this.heading, this.subHeading, required this.html, this.image, this.order = 0});

  factory BlogSection.fromJson(Map<String, dynamic> j) => BlogSection(
    heading: J.str(j['heading']),
    subHeading: J.strOrNull(j['subHeading']),
    html: J.str(j['content']),
    image: J.strOrNull(j['image']),
    order: J.integer(j['order']),
  );

  final String heading;
  final String? subHeading;

  /// Rich text from the admin editor; render only through SafeHtml.
  final String html;
  final String? image;
  final int order;
}

class BlogFaq {
  const BlogFaq(this.question, this.answer);
  final String question;
  final String answer;
}

/// A published post: list rows (GET /v1/blogs/public) carry the summary fields,
/// the detail (GET /v1/blogs/public/:slug) adds sections and FAQs.
class BlogPost extends Equatable {
  const BlogPost({
    required this.id,
    required this.slug,
    required this.heading,
    this.subDescription,
    this.excerpt,
    this.headerImage,
    this.featuredImage,
    this.author = '',
    this.categorySlug,
    this.categoryName,
    this.tags = const [],
    this.views,
    this.publishedAt,
    this.sections = const [],
    this.faqs = const [],
  });

  factory BlogPost.fromJson(Map<String, dynamic> j) {
    final sections =
        J.maps(j['contentSections']).where((s) => s['isActive'] != false).map(BlogSection.fromJson).toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final faqs = J.maps(j['faqs']).where((f) => f['isActive'] != false).toList()
      ..sort((a, b) => J.integer(a['order']).compareTo(J.integer(b['order'])));
    return BlogPost(
      id: J.strOrNull(j['blogId']) ?? J.id(j['_id']),
      slug: J.str(j['slug']),
      heading: J.str(j['heading'], 'Untitled'),
      subDescription: J.strOrNull(j['subDescription']),
      excerpt: J.strOrNull(j['excerpt']),
      headerImage: J.strOrNull(j['headerImage']),
      featuredImage: J.strOrNull(j['featuredImage']),
      author: J.str(j['author']),
      categorySlug: J.strOrNull(j['categorySlug']),
      categoryName: J.strOrNull(j['categoryName']) ?? J.strOrNull(j['category']),
      tags: J.strings(j['tags']),
      views: j['views'] == null ? null : J.integer(j['views']),
      publishedAt: J.date(j['publishedAt']) ?? J.date(j['createdAt']),
      sections: sections,
      faqs: [
        for (final f in faqs)
          if (J.str(f['question']).isNotEmpty) BlogFaq(J.str(f['question']), J.str(f['answer'])),
      ],
    );
  }

  final String id;
  final String slug;
  final String heading;
  final String? subDescription;
  final String? excerpt;
  final String? headerImage;
  final String? featuredImage;
  final String author;
  final String? categorySlug;
  final String? categoryName;
  final List<String> tags;
  final int? views;
  final DateTime? publishedAt;
  final List<BlogSection> sections;
  final List<BlogFaq> faqs;

  /// Website blogCategoryLabel.
  String get categoryLabel => (categoryName?.trim().isNotEmpty ?? false) ? categoryName!.trim() : 'Uncategorized';

  String? get cardImage => featuredImage ?? headerImage;
  String? get heroImage => headerImage ?? featuredImage;

  /// Card date "May 27, 2026"; article date "27 May 2026" (website formats).
  String get cardDate => publishedAt == null ? '' : DateFormat('MMMM d, yyyy').format(publishedAt!.toLocal());
  String get articleDate => publishedAt == null ? '' : DateFormat('d MMMM yyyy').format(publishedAt!.toLocal());

  String get summary => excerpt ?? subDescription ?? '';

  /// Website authorInitials.
  String get authorInitials {
    final parts = author.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length.clamp(0, 2)).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  List<Object?> get props => [id, slug, heading, publishedAt, views, sections.length];
}

class BlogCategory extends Equatable {
  const BlogCategory({required this.slug, required this.name, this.description, this.postCount = 0});

  factory BlogCategory.fromJson(Map<String, dynamic> j) => BlogCategory(
    slug: J.str(j['slug']),
    name: J.str(j['name']),
    description: J.strOrNull(j['description']),
    postCount: J.integer(j['postCount']),
  );

  final String slug;
  final String name;
  final String? description;
  final int postCount;

  @override
  List<Object?> get props => [slug, name, description, postCount];
}

class BlogFilters extends Equatable {
  const BlogFilters({this.categorySlug, this.search = ''});

  final String? categorySlug;
  final String search;

  /// Website list order: newest published first.
  Map<String, dynamic> toQuery() => {
    'sortBy': 'publishedAt',
    'sortOrder': 'desc',
    'categorySlug': ?categorySlug,
    if (search.trim().isNotEmpty) 'search': search.trim(),
  };

  BlogFilters copyWith({String? categorySlug, bool clearCategory = false, String? search}) => BlogFilters(
    categorySlug: clearCategory ? null : (categorySlug ?? this.categorySlug),
    search: search ?? this.search,
  );

  @override
  List<Object?> get props => [categorySlug, search];
}
