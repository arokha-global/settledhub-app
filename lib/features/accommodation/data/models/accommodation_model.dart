import 'package:equatable/equatable.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/json.dart';

/// An accommodation listing (backend schemas/accommodation.schema.ts).
/// The list endpoint returns a subset (ACCOMMODATION_LIST_SELECT, first image only);
/// GET /v1/accommodation/:id returns everything plus the populated host.
class Accommodation extends Equatable {
  const Accommodation({
    required this.id,
    this.ownerId,
    required this.title,
    this.description,
    this.propertyType,
    this.posterType,
    this.intent,
    this.street,
    this.city,
    this.postcode,
    this.nearestUni,
    this.bedrooms,
    this.bathrooms,
    this.rentPerWeek,
    this.deposit,
    this.availableFrom,
    this.minLease,
    this.furnished,
    this.billsIncluded = const [],
    this.billsDetail,
    this.amenities = const [],
    this.imageUrls = const [],
    this.contactEmail,
    this.contactPhone,
    this.hostName,
    this.createdAt,
  });

  final String id;

  /// Listing owner's user id (populated or plain `userId`), for Message the owner.
  final String? ownerId;
  final String title;
  final String? description;
  final String? propertyType;
  final String? posterType;
  final String? intent;
  final String? street;
  final String? city;
  final String? postcode;
  final String? nearestUni;
  final int? bedrooms;
  final int? bathrooms;
  final double? rentPerWeek;
  final double? deposit;
  final DateTime? availableFrom;
  final String? minLease;
  final String? furnished;
  final List<String> billsIncluded;
  final String? billsDetail;
  final List<String> amenities;
  final List<String> imageUrls;
  final String? contactEmail;
  final String? contactPhone;
  final String? hostName;
  final DateTime? createdAt;

  String? get coverImage => imageUrls.isEmpty ? null : imageUrls.first;

  bool get hasBillsIncluded => billsIncluded.isNotEmpty;

  /// "Manchester, M13 9PL" — never the street, which is shown only on the detail screen.
  String get locationLabel => [city, postcode].whereType<String>().join(', ');

  /// Rough monthly figure, as the website shows (weekly × 52 / 12).
  double? get rentPerMonth => rentPerWeek == null ? null : rentPerWeek! * 52 / 12;

  factory Accommodation.fromJson(Map<String, dynamic> json) {
    final address = J.map(json['address']);
    final host = J.map(json['userId']);
    final hostProfile = J.map(host['profile']);
    final hostName = J.strOrNull(host['name']) ??
        J.strOrNull([hostProfile['firstName'], hostProfile['lastName']].whereType<String>().join(' '));
    return Accommodation(
      id: J.id(json['_id'] ?? json['id']),
      ownerId: J.refId(json['userId']),
      title: J.str(json['title'], 'Untitled listing'),
      description: J.strOrNull(json['description']),
      propertyType: J.strOrNull(json['propertyType']),
      posterType: J.strOrNull(json['posterType']),
      intent: J.strOrNull(json['intent']),
      street: J.strOrNull(address['street']),
      city: J.strOrNull(address['city'] ?? json['city']),
      postcode: J.strOrNull(address['postcode']),
      nearestUni: J.strOrNull(address['nearestUni']),
      bedrooms: json['bedrooms'] == null ? null : J.integer(json['bedrooms']),
      bathrooms: json['bathrooms'] == null ? null : J.integer(json['bathrooms']),
      rentPerWeek: J.dblOrNull(json['rentPerWeek']),
      deposit: J.dblOrNull(json['deposit']),
      availableFrom: J.dateOnly(json['availableFrom']),
      minLease: J.strOrNull(json['minLease']),
      furnished: J.strOrNull(json['furnished']),
      billsIncluded: _billList(json['billsIncluded']),
      billsDetail: J.strOrNull(json['billsDetail']),
      amenities: J.strings(json['amenities']),
      imageUrls: J.strings(json['imageUrls']).map(resolveUrl).toList(),
      contactEmail: J.strOrNull(json['contactEmail']),
      contactPhone: J.strOrNull(json['contactPhone']),
      hostName: hostName,
      createdAt: J.date(json['createdAt']),
    );
  }

  // Older listings stored billsIncluded as a boolean.
  static const List<String> _billsTrue = ['All bills'];
  static List<String> _billList(dynamic v) {
    if (v is bool) return v ? _billsTrue : const [];
    return J.strings(v);
  }

  /// Uploads saved as site-relative paths are served by the website.
  static String resolveUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (url.startsWith('//')) return 'https:$url';
    return '${AppConfig.websiteUrl}${url.startsWith('/') ? '' : '/'}$url';
  }

  @override
  List<Object?> get props => [id, title, rentPerWeek, imageUrls, availableFrom];
}

/// Filters supported by GET /v1/accommodation (accommodation.service.ts findAll).
class AccommodationFilters extends Equatable {
  const AccommodationFilters({this.search, this.city, this.minRent, this.maxRent, this.bedrooms});

  final String? search;
  final String? city;
  final int? minRent;
  final int? maxRent;
  final int? bedrooms;

  bool get isEmpty =>
      (search?.isEmpty ?? true) && (city?.isEmpty ?? true) && minRent == null && maxRent == null && bedrooms == null;

  int get activeCount => [city, minRent, maxRent, bedrooms].where((v) => v != null && v != '').length;

  Map<String, dynamic> toQuery() => {
        'search': search,
        'city': city,
        'minRent': minRent,
        'maxRent': maxRent,
        'bedrooms': bedrooms,
      };

  AccommodationFilters copyWith({
    String? search,
    String? city,
    int? minRent,
    int? maxRent,
    int? bedrooms,
    bool clearCity = false,
    bool clearRent = false,
    bool clearBedrooms = false,
  }) =>
      AccommodationFilters(
        search: search ?? this.search,
        city: clearCity ? null : (city ?? this.city),
        minRent: clearRent ? null : (minRent ?? this.minRent),
        maxRent: clearRent ? null : (maxRent ?? this.maxRent),
        bedrooms: clearBedrooms ? null : (bedrooms ?? this.bedrooms),
      );

  @override
  List<Object?> get props => [search, city, minRent, maxRent, bedrooms];
}
