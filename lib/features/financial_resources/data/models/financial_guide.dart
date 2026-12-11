import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';
import 'financial_guides_content.dart';

class GuideSection {
  const GuideSection(this.heading, {this.paragraphs = const [], this.bullets = const []});
  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;
}

class FinancialGuide {
  const FinancialGuide({
    required this.path,
    required this.categorySlug,
    required this.title,
    required this.intro,
    required this.sections,
    this.offersGuidanceRequest = false,
  });

  /// Segment after /loans/ on the website, e.g. "bank-accounts".
  final String path;
  final String categorySlug;
  final String title;
  final String intro;
  final List<GuideSection> sections;
  final bool offersGuidanceRequest;

  static FinancialGuide? byPath(String path) {
    for (final g in kFinancialGuides) {
      if (g.path == path) return g;
    }
    return null;
  }

  static FinancialGuide? byCategorySlug(String slug) {
    for (final g in kFinancialGuides) {
      if (g.categorySlug == slug) return g;
    }
    return null;
  }
}

const String kFinancialDisclaimerLong =
    'This content is for general educational purposes only and does not constitute financial advice.';

/// Website categoryHref map: category slug to the path after `/loans/`.
const Map<String, String> kCategoryPaths = {
  'uk-bank-accounts': 'bank-accounts',
  'budget-planner': 'budget',
  'scholarships': 'scholarships',
  'uk-credit-score': 'credit-score',
  'credit-cards': 'credit-cards',
  'emergency-support': 'emergency-support',
  'income-tax': 'tax',
  'student-discounts': 'discounts',
};

/// A card on the /loans hub (GET /v1/financial-resources/categories).
class FinancialCategory extends Equatable {
  const FinancialCategory({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.ctaText,
    required this.slug,
    required this.displayOrder,
  });

  factory FinancialCategory.fromJson(Map<String, dynamic> j) => FinancialCategory(
    id: J.strOrNull(j['financialCategoryId']) ?? J.id(j['_id']),
    title: J.str(j['title']),
    description: J.str(j['description']),
    icon: J.str(j['icon']),
    ctaText: J.strOrNull(j['ctaText']) ?? 'Learn more',
    slug: J.str(j['slug']),
    displayOrder: J.integer(j['displayOrder']),
  );

  final String id;
  final String title;
  final String description;
  final String icon;
  final String ctaText;
  final String slug;
  final int displayOrder;

  String get websitePath => '/loans/${kCategoryPaths[slug] ?? slug}';

  /// The bundled guide for this card, when the app has one.
  FinancialGuide? get guide => FinancialGuide.byCategorySlug(slug);

  @override
  List<Object?> get props => [id, title, description, icon, ctaText, slug, displayOrder];
}

/// Website AdvisorRequestDialog TOPICS, in order.
const List<String> kGuidanceTopics = ['Budgeting', 'UK Credit Score', 'Scholarships', 'Emergency support', 'General'];

/// preferredContactMethod value -> label.
const Map<String, String> kContactMethods = {'email': 'Email', 'phone': 'Phone', 'either': 'Either'};
