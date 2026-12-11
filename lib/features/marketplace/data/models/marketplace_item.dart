import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';
import '../../../../core/utils/formatters.dart';
import '../../../accommodation/data/models/accommodation_model.dart';

/// Top-level categories (frontend lib/marketplace-categories.ts; API uses the slug).
const Map<String, String> kMarketplaceCategories = {
  'electronics': 'Electronics',
  'furniture': 'Furniture',
  'books': 'Books & Study',
  'clothing': 'Clothing & Accessories',
  'vehicles': 'Vehicles & Transport',
  'home-appliances': 'Home Appliances',
  'garden': 'Garden & Outdoor',
  'sports': 'Sports & Fitness',
  'hobbies': 'Hobbies & Crafts',
  'kitchen': 'Kitchen & Dining',
  'baby-kids': 'Baby & Kids',
  'health-beauty': 'Health & Beauty',
  'other': 'Other',
};

/// Conditions (frontend lib/marketplace-condition.ts).
const Map<String, String> kMarketplaceConditions = {
  'new': 'New',
  'like-new': 'Like New',
  'good': 'Good',
  'fair': 'Fair',
};

/// Sort options GET /v1/marketplace understands.
const Map<String, String> kMarketplaceSorts = {
  'newest': 'Newest',
  'price_asc': 'Price: low to high',
  'price_desc': 'Price: high to low',
  'oldest': 'Oldest',
};

/// A marketplace listing (schemas/marketplace-listing.schema.ts). Price is in pence.
class MarketplaceItem extends Equatable {
  const MarketplaceItem({
    required this.id,
    this.ownerId,
    required this.title,
    this.category,
    this.subcategory,
    this.condition,
    this.description,
    this.pricePence,
    this.city,
    this.region,
    this.photos = const [],
    this.posterName,
    this.contactPhone,
    this.whatsAppNumber,
    this.linkUrl,
    this.linkDisplayName,
    this.createdAt,
  });

  final String id;

  /// Listing owner's user id (populated or plain `userId`), for Message the owner.
  final String? ownerId;
  final String title;
  final String? category;
  final String? subcategory;
  final String? condition;
  final String? description;
  final int? pricePence;
  final String? city;
  final String? region;
  final List<String> photos;
  final String? posterName;
  final String? contactPhone;
  final String? whatsAppNumber;
  final String? linkUrl;
  final String? linkDisplayName;
  final DateTime? createdAt;

  String get priceLabel => Formatters.pence(pricePence);

  String get categoryLabel => kMarketplaceCategories[category] ?? Formatters.label(category);

  /// Handles both slugs ("like-new") and labels ("Like New") stored by older posts.
  String? get conditionLabel {
    final c = condition?.trim();
    if (c == null || c.isEmpty) return null;
    final slug = c.toLowerCase().replaceAll(' ', '-');
    return kMarketplaceConditions[slug] ?? c;
  }

  String get locationLabel => [city, region].whereType<String>().where((s) => s.isNotEmpty).join(', ');

  String? get coverPhoto => photos.isEmpty ? null : photos.first;

  bool get hasContact => contactPhone != null || whatsAppNumber != null || linkUrl != null;

  /// wa.me link for the seller's WhatsApp number (digits only, as the website does).
  Uri? get whatsAppUri {
    final digits = whatsAppNumber?.replaceAll(RegExp(r'\D'), '') ?? '';
    return digits.isEmpty ? null : Uri.parse('https://wa.me/$digits');
  }

  Uri? get linkUri {
    final raw = linkUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    final uri = Uri.tryParse(raw.startsWith('http') ? raw : 'https://$raw');
    return uri == null || uri.host.isEmpty ? null : uri;
  }

  factory MarketplaceItem.fromJson(Map<String, dynamic> json) {
    final price = J.dblOrNull(json['price']);
    return MarketplaceItem(
      id: J.id(json['_id'] ?? json['id']),
      ownerId: J.refId(json['userId']),
      title: J.str(json['title'], 'Untitled item'),
      category: J.strOrNull(json['category']),
      subcategory: J.strOrNull(json['subcategory']),
      condition: J.strOrNull(json['condition']),
      description: J.strOrNull(json['description']),
      pricePence: price?.round(),
      city: J.strOrNull(json['city']),
      region: J.strOrNull(json['region']),
      photos: J.strings(json['photos']).map(Accommodation.resolveUrl).toList(),
      posterName: J.strOrNull(json['posterName']),
      contactPhone: J.strOrNull(json['contactPhone']),
      whatsAppNumber: J.strOrNull(json['whatsAppNumber']),
      linkUrl: J.strOrNull(json['linkUrl']),
      linkDisplayName: J.strOrNull(json['linkDisplayName']),
      createdAt: J.date(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [id, title, pricePence, photos, condition];
}

/// Filters for GET /v1/marketplace. [maxPricePounds] is converted to pence for the API.
class MarketplaceFilters extends Equatable {
  const MarketplaceFilters({
    this.search,
    this.category,
    this.conditions = const {},
    this.maxPricePounds,
    this.city,
    this.sort = 'newest',
  });

  final String? search;
  final String? category;
  final Set<String> conditions;
  final int? maxPricePounds;
  final String? city;
  final String sort;

  int get activeCount =>
      (conditions.isNotEmpty ? 1 : 0) +
      (maxPricePounds != null ? 1 : 0) +
      ((city?.isNotEmpty ?? false) ? 1 : 0) +
      (sort != 'newest' ? 1 : 0);

  bool get isEmpty => (search?.isEmpty ?? true) && category == null && activeCount == 0;

  Map<String, dynamic> toQuery() => {
        'search': search,
        'category': category,
        'condition': conditions.isEmpty ? null : (conditions.toList()..sort()).join(','),
        'maxPrice': maxPricePounds == null ? null : maxPricePounds! * 100,
        'city': city,
        'sort': sort,
      };

  MarketplaceFilters copyWith({
    String? search,
    String? category,
    bool clearCategory = false,
  }) =>
      MarketplaceFilters(
        search: search ?? this.search,
        category: clearCategory ? null : (category ?? this.category),
        conditions: conditions,
        maxPricePounds: maxPricePounds,
        city: city,
        sort: sort,
      );

  /// Replaces the sheet-controlled filters, keeping search and category.
  MarketplaceFilters withSheet({
    required Set<String> conditions,
    required int? maxPricePounds,
    required String? city,
    required String sort,
  }) =>
      MarketplaceFilters(
        search: search,
        category: category,
        conditions: conditions,
        maxPricePounds: maxPricePounds,
        city: (city?.trim().isEmpty ?? true) ? null : city!.trim(),
        sort: sort,
      );

  @override
  List<Object?> get props => [search, category, conditions.toList()..sort(), maxPricePounds, city, sort];
}
