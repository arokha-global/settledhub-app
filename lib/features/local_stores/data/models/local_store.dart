import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';
import '../../../accommodation/data/models/accommodation_model.dart';

/// Store categories (website LocalStoresPageClient + admin AdminStoreForm). The API matches them exactly.
const List<String> kStoreCategories = [
  'Indian Grocery',
  'South Asian Takeaway',
  'Electronics & SIM',
  'Clothing & Fashion',
  'Stationery & Connects',
  'Health & Pharmacy',
  'Barbers & Salons',
  'Laundry & Dry Clean',
  'Miscellaneous',
];

/// City filter options on the website's local stores page.
const List<String> kStoreCities = [
  'London',
  'Manchester',
  'Birmingham',
  'Leeds',
  'Edinburgh',
  'Glasgow',
  'Bristol',
  'Nottingham',
  'Coventry',
  'Sheffield',
];

/// A store discount (schemas/local-store.schema.ts StorePromotion). [expiry] is a calendar day.
class StorePromotion extends Equatable {
  const StorePromotion({required this.title, required this.discount, required this.code, this.expiry, this.terms});

  final String title;
  final String discount;
  final String code;
  final DateTime? expiry;
  final String? terms;

  bool isExpired([DateTime? now]) {
    if (expiry == null) return false;
    final n = now ?? DateTime.now();
    return expiry!.isBefore(DateTime(n.year, n.month, n.day));
  }

  factory StorePromotion.fromJson(Map<String, dynamic> json) => StorePromotion(
    title: J.str(json['title']),
    discount: J.str(json['discount']),
    code: J.str(json['code']).toUpperCase(),
    expiry: J.dateOnly(json['expiry']),
    terms: J.strOrNull(json['terms']),
  );

  @override
  List<Object?> get props => [title, discount, code, expiry, terms];
}

/// A curated local store (schemas/local-store.schema.ts). Stores are opened by [slug].
class LocalStore extends Equatable {
  const LocalStore({
    required this.id,
    required this.slug,
    required this.name,
    this.category,
    this.description,
    this.coverImage,
    this.street,
    this.district,
    this.city,
    this.region,
    this.postcode,
    this.phone,
    this.email,
    this.website,
    this.promotions = const [],
    this.acceptsStudentDiscount = false,
  });

  final String id;
  final String slug;
  final String name;
  final String? category;
  final String? description;
  final String? coverImage;
  final String? street;
  final String? district;
  final String? city;
  final String? region;
  final String? postcode;
  final String? phone;
  final String? email;
  final String? website;
  final List<StorePromotion> promotions;
  final bool acceptsStudentDiscount;

  /// Website falls back to "Local Store" when no category is set.
  String get categoryLabel => category ?? 'Local Store';

  String get address => [street, district, city, region, postcode].whereType<String>().join(', ');

  bool get hasContact => phone != null || email != null || websiteUri != null;

  Uri? get websiteUri {
    final raw = website?.trim();
    if (raw == null || raw.isEmpty) return null;
    final uri = Uri.tryParse(raw.startsWith('http') ? raw : 'https://$raw');
    return uri == null || uri.host.isEmpty ? null : uri;
  }

  String? get websiteLabel => website?.replaceFirst(RegExp(r'^https?://'), '');

  /// Google Maps search for the store's address (or name + city when there is no street).
  Uri? get directionsUri {
    final query = street != null || postcode != null ? '$name, $address' : (city == null ? null : '$name, $city');
    if (query == null) return null;
    return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': query});
  }

  factory LocalStore.fromJson(Map<String, dynamic> json) {
    final address = J.map(json['address']);
    final contact = J.map(json['contact']);
    final cover = J.strOrNull(json['coverImage']);
    return LocalStore(
      id: J.id(json['_id'] ?? json['id']),
      slug: J.str(json['slug']),
      name: J.str(json['name'], 'Untitled Store'),
      category: J.strOrNull(json['category']),
      description: J.strOrNull(json['description']),
      coverImage: cover == null ? null : Accommodation.resolveUrl(cover),
      street: J.strOrNull(address['street']),
      district: J.strOrNull(address['district']),
      city: J.strOrNull(address['city']),
      region: J.strOrNull(address['region']),
      postcode: J.strOrNull(address['postcode']),
      phone: J.strOrNull(contact['phone']),
      email: J.strOrNull(contact['email']),
      website: J.strOrNull(contact['website']),
      promotions: J.maps(json['promotions']).map(StorePromotion.fromJson).where((p) => p.code.isNotEmpty).toList(),
      acceptsStudentDiscount: J.boolean(json['acceptsStudentDiscount']),
    );
  }

  @override
  List<Object?> get props => [id, slug, name, promotions];
}

/// Filters for GET /v1/local-stores (local-stores.service.ts findAll).
class StoreFilters extends Equatable {
  const StoreFilters({this.search, this.category, this.city});

  final String? search;
  final String? category;
  final String? city;

  int get activeCount => city != null ? 1 : 0;

  bool get isEmpty => (search?.isEmpty ?? true) && category == null && city == null;

  Map<String, dynamic> toQuery() => {
    'search': (search?.isEmpty ?? true) ? null : search,
    'category': category,
    'city': city,
  };

  StoreFilters copyWith({String? search, String? category, bool clearCategory = false}) => StoreFilters(
    search: search ?? this.search,
    category: clearCategory ? null : (category ?? this.category),
    city: city,
  );

  StoreFilters withCity(String? city) => StoreFilters(search: search, category: category, city: city);

  @override
  List<Object?> get props => [search, category, city];
}
