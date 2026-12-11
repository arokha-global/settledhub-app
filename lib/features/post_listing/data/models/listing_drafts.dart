import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';

/// A photo on a form: either already uploaded ([url]) or picked on the device ([path]/[bytes]).
class DraftPhoto extends Equatable {
  const DraftPhoto.uploaded(String this.url) : path = null, bytes = null, name = null;
  const DraftPhoto.local({required this.name, this.path, this.bytes}) : url = null;

  final String? url;
  final String? path;
  final List<int>? bytes;
  final String? name;

  bool get isUploaded => url != null;

  @override
  List<Object?> get props => [url, path, name, bytes?.length];
}

/// Max photo size the upload endpoint accepts.
const int kMaxPhotoBytes = 5 * 1024 * 1024;

// Option lists from the website's create form ([module]/new/page.tsx and lib/accommodation-*.ts).
const List<(String, String)> kPosterTypes = [
  ('tenant', 'Tenant looking for accommodation'),
  ('landlord', 'Landlord listing a property'),
  ('agent', 'Agent representing a property'),
];
const List<(String, String)> kIntents = [
  ('whole_property', 'Whole Property'),
  ('single_room', 'Single Room'),
  ('flatmate_wanted', 'Flatmate Wanted'),
];
const List<(String, String)> kPropertyTypes = [
  ('studio', 'Studio'),
  ('flat', 'Flat'),
  ('house', 'House'),
  ('shared_house', 'Shared House'),
  ('student_halls', 'Student Halls'),
];
const List<(String, String)> kFurnished = [
  ('furnished', 'Furnished'),
  ('semi-furnished', 'Semi-Furnished'),
  ('unfurnished', 'Unfurnished / No Furniture'),
];
const List<(String, String)> kRefurbished = [
  ('refurbished', 'Refurbished'),
  ('semi-refurbished', 'Semi-Refurbished'),
  ('not-refurbished', 'Not Refurbished'),
];
const List<(String, String)> kMinLease = [('1', '1 month'), ('3', '3 months'), ('6', '6 months'), ('12', '12 months')];
const List<String> kBills = ['Electricity', 'Gas', 'Internet', 'Water', 'Waste'];
const List<String> kAmenities = [
  'WiFi',
  'Parking',
  'Washing Machine',
  'Dryer',
  'Dishwasher',
  'Central Heating',
  'Garden',
  'Balcony',
  'Gym',
  'Security',
  'Furnished',
  'Pet Friendly',
];
const List<String> kAccommodationSteps = [
  'Poster Type & Intent',
  'Property Details',
  'Address',
  'Pricing & Availability',
  'Amenities & Photos',
  'Documents & Review',
];
const int kMaxAccommodationPhotos = 10;

const List<(String, String)> kConditions = [
  ('new', 'New'),
  ('like-new', 'Like New'),
  ('good', 'Good'),
  ('fair', 'Fair'),
];
const int kMaxMarketplacePhotos = 8;

/// Website UK_POSTCODE_RE on the accommodation form.
final RegExp kUkPostcode = RegExp(r'^[A-Z]{1,2}[0-9][0-9A-Z]?\s?[0-9][A-Z]{2}$');

String? _opt(String v) => v.trim().isEmpty ? null : v.trim();
num? _num(String v) => num.tryParse(v.trim());
String _numText(dynamic v) => v == null ? '' : (v is num && v == v.roundToDouble() ? v.toInt().toString() : '$v');

class AccommodationDraft extends Equatable {
  const AccommodationDraft({
    this.posterType = 'tenant',
    this.intent = 'whole_property',
    this.contactEmail = '',
    this.contactPhone = '',
    this.title = '',
    this.propertyType = '',
    this.bedrooms = '',
    this.bathrooms = '',
    this.floor = '',
    this.furnished = '',
    this.refurbished = '',
    this.street = '',
    this.region = '',
    this.city = '',
    this.district = '',
    this.postcode = '',
    this.nearestUni = '',
    this.description = '',
    this.monthlyRent = '',
    this.deposit = '',
    this.availableFrom,
    this.minLease = '',
    this.billsIncluded = const [],
    this.amenities = const [],
    this.photos = const [],
    this.documentUrls = const [],
  });

  /// Prefill for editing, from GET /v1/accommodation/:id. Rent is stored per week; the form asks per month.
  factory AccommodationDraft.fromJson(Map<String, dynamic> j) {
    final a = J.map(j['address']);
    final week = J.dblOrNull(j['rentPerWeek']);
    return AccommodationDraft(
      posterType: J.str(j['posterType'], 'tenant'),
      intent: J.str(j['intent'], 'whole_property'),
      contactEmail: J.str(j['contactEmail']),
      contactPhone: J.str(j['contactPhone']),
      title: J.str(j['title']),
      propertyType: J.str(j['propertyType']),
      bedrooms: _numText(j['bedrooms']),
      bathrooms: _numText(j['bathrooms']),
      floor: J.str(j['floor']),
      furnished: J.str(j['furnished']),
      refurbished: J.str(j['refurbished']),
      street: J.str(a['street']),
      region: J.str(a['region']),
      city: J.str(a['city']),
      district: J.str(a['district']),
      postcode: J.str(a['postcode']),
      nearestUni: J.str(a['nearestUni']),
      description: J.str(j['description']),
      monthlyRent: week == null ? '' : (week * 4.33).round().toString(),
      deposit: _numText(j['deposit']),
      availableFrom: J.date(j['availableFrom']),
      minLease: J.str(j['minLease']),
      billsIncluded: J.strings(j['billsIncluded']),
      amenities: J.strings(j['amenities']),
      photos: [for (final u in J.strings(j['imageUrls'])) DraftPhoto.uploaded(u)],
      documentUrls: J.strings(j['documentUrls']),
    );
  }

  final String posterType;
  final String intent;
  final String contactEmail;
  final String contactPhone;
  final String title;
  final String propertyType;
  final String bedrooms;
  final String bathrooms;
  final String floor;
  final String furnished;
  final String refurbished;
  final String street;
  final String region;
  final String city;
  final String district;
  final String postcode;
  final String nearestUni;
  final String description;

  /// Pounds per month, as typed.
  final String monthlyRent;

  /// Pounds.
  final String deposit;
  final DateTime? availableFrom;
  final String minLease;
  final List<String> billsIncluded;
  final List<String> amenities;
  final List<DraftPhoto> photos;
  final List<String> documentUrls;

  /// Website isAccommodationStepValid, as messages for the fields that block [step].
  Map<String, String> stepErrors(int step) {
    final e = <String, String>{};
    void req(String key, String value, String label) {
      if (value.trim().isEmpty) e[key] = '$label is required';
    }

    switch (step) {
      case 0:
        req('contactEmail', contactEmail, 'Contact email');
        if (contactEmail.trim().isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(contactEmail.trim())) {
          e['contactEmail'] = 'Enter a valid email address';
        }
        req('contactPhone', contactPhone, 'Contact phone number');
      case 1:
        req('title', title, 'Title');
        req('propertyType', propertyType, 'Property type');
        req('bedrooms', bedrooms, 'Bedrooms');
        req('bathrooms', bathrooms, 'Bathrooms');
        req('furnished', furnished, 'Furnished status');
        req('description', description, 'Description');
      case 2:
        req('street', street, 'Street address');
        req('city', city, 'City / Town');
        req('postcode', postcode, 'Postcode');
        if (postcode.trim().isNotEmpty && !kUkPostcode.hasMatch(postcode.trim().toUpperCase())) {
          e['postcode'] = 'Invalid Pin';
        }
      case 3:
        req('monthlyRent', monthlyRent, 'Monthly rent');
        if (monthlyRent.trim().isNotEmpty && (_num(monthlyRent) ?? -1) <= 0) e['monthlyRent'] = 'Enter a valid amount';
        req('deposit', deposit, 'Deposit');
        if (deposit.trim().isNotEmpty && (_num(deposit) ?? -1) < 0) e['deposit'] = 'Enter a valid amount';
        if (availableFrom == null) e['availableFrom'] = 'Available from is required';
        req('minLease', minLease, 'Minimum lease');
      case 4:
        if (photos.isEmpty) e['photos'] = 'Add at least one photo';
    }
    return e;
  }

  /// Website handleSubmit payload. [imageUrls] are the uploaded photo URLs, in order.
  /// [forCreate] adds approvalStatus PENDING_REVIEW, as the website does; edits leave the status alone.
  Map<String, dynamic> toJson({required List<String> imageUrls, bool forCreate = true}) {
    final monthly = _num(monthlyRent);
    final address = <String, dynamic>{
      'street': ?_opt(street),
      'region': ?_opt(region),
      'city': ?_opt(city),
      'district': ?_opt(district),
      'postcode': ?_opt(postcode.toUpperCase()),
      'nearestUni': ?_opt(nearestUni),
    };
    return {
      'title': _opt(title) ?? 'Untitled accommodation',
      'posterType': posterType,
      'intent': intent,
      'contactEmail': ?_opt(contactEmail),
      'contactPhone': ?_opt(contactPhone),
      'propertyType': ?_opt(propertyType),
      'bedrooms': ?_num(bedrooms),
      'bathrooms': ?_num(bathrooms),
      'floor': ?_opt(floor),
      'furnished': ?_opt(furnished),
      'refurbished': ?_opt(refurbished),
      'address': address,
      'description': ?_opt(description),
      'rentPerWeek': ?(monthly == null ? null : (monthly / 4.33 * 100).round() / 100),
      'deposit': ?_num(deposit),
      'availableFrom': ?availableFrom?.toUtc().toIso8601String(),
      'minLease': ?_opt(minLease),
      if (billsIncluded.isNotEmpty) 'billsIncluded': billsIncluded,
      if (amenities.isNotEmpty) 'amenities': amenities,
      if (imageUrls.isNotEmpty) 'imageUrls': imageUrls,
      if (documentUrls.isNotEmpty) 'documentUrls': documentUrls,
      if (forCreate) 'approvalStatus': 'PENDING_REVIEW',
    };
  }

  AccommodationDraft copyWith({
    String? posterType,
    String? intent,
    String? contactEmail,
    String? contactPhone,
    String? title,
    String? propertyType,
    String? bedrooms,
    String? bathrooms,
    String? floor,
    String? furnished,
    String? refurbished,
    String? street,
    String? region,
    String? city,
    String? district,
    String? postcode,
    String? nearestUni,
    String? description,
    String? monthlyRent,
    String? deposit,
    DateTime? availableFrom,
    String? minLease,
    List<String>? billsIncluded,
    List<String>? amenities,
    List<DraftPhoto>? photos,
    List<String>? documentUrls,
  }) => AccommodationDraft(
    posterType: posterType ?? this.posterType,
    intent: intent ?? this.intent,
    contactEmail: contactEmail ?? this.contactEmail,
    contactPhone: contactPhone ?? this.contactPhone,
    title: title ?? this.title,
    propertyType: propertyType ?? this.propertyType,
    bedrooms: bedrooms ?? this.bedrooms,
    bathrooms: bathrooms ?? this.bathrooms,
    floor: floor ?? this.floor,
    furnished: furnished ?? this.furnished,
    refurbished: refurbished ?? this.refurbished,
    street: street ?? this.street,
    region: region ?? this.region,
    city: city ?? this.city,
    district: district ?? this.district,
    postcode: postcode ?? this.postcode,
    nearestUni: nearestUni ?? this.nearestUni,
    description: description ?? this.description,
    monthlyRent: monthlyRent ?? this.monthlyRent,
    deposit: deposit ?? this.deposit,
    availableFrom: availableFrom ?? this.availableFrom,
    minLease: minLease ?? this.minLease,
    billsIncluded: billsIncluded ?? this.billsIncluded,
    amenities: amenities ?? this.amenities,
    photos: photos ?? this.photos,
    documentUrls: documentUrls ?? this.documentUrls,
  );

  @override
  List<Object?> get props => [toJson(imageUrls: const []), photos];
}

class MarketplaceDraft extends Equatable {
  const MarketplaceDraft({
    this.title = '',
    this.price = '',
    this.category = '',
    this.subcategory = '',
    this.condition = '',
    this.city = '',
    this.region = '',
    this.description = '',
    this.posterName = '',
    this.contactPhone = '',
    this.whatsAppNumber = '',
    this.linkUrl = '',
    this.linkDisplayName = '',
    this.photos = const [],
  });

  /// Prefill for editing. Price is stored in pence; the form takes pounds.
  factory MarketplaceDraft.fromJson(Map<String, dynamic> j) {
    final pence = J.dblOrNull(j['price']);
    return MarketplaceDraft(
      title: J.str(j['title']),
      price: pence == null ? '' : _numText(pence / 100),
      category: J.str(j['category']),
      subcategory: J.str(j['subcategory']),
      condition: J.str(j['condition']),
      city: J.str(j['city']),
      region: J.str(j['region']),
      description: J.str(j['description']),
      posterName: J.str(j['posterName']),
      contactPhone: J.str(j['contactPhone']),
      whatsAppNumber: J.str(j['whatsAppNumber']),
      linkUrl: J.str(j['linkUrl']),
      linkDisplayName: J.str(j['linkDisplayName']),
      photos: [for (final u in J.strings(j['photos'])) DraftPhoto.uploaded(u)],
    );
  }

  final String title;

  /// Pounds, as typed.
  final String price;
  final String category;
  final String subcategory;
  final String condition;
  final String city;
  final String region;
  final String description;
  final String posterName;
  final String contactPhone;
  final String whatsAppNumber;
  final String linkUrl;
  final String linkDisplayName;
  final List<DraftPhoto> photos;

  /// The website sends anything; the app asks for what the listing needs to make sense.
  Map<String, String> errors() {
    final e = <String, String>{};
    if (title.trim().isEmpty) e['title'] = 'Item title is required';
    if (category.isEmpty) e['category'] = 'Category is required';
    final p = _num(price);
    if (price.trim().isEmpty) {
      e['price'] = 'Price is required';
    } else if (p == null || p < 0) {
      e['price'] = 'Enter a valid price';
    }
    if (linkUrl.trim().isNotEmpty) {
      final u = Uri.tryParse(linkUrl.trim());
      if (u == null || !(u.scheme == 'https' || u.scheme == 'http') || u.host.isEmpty) {
        e['linkUrl'] = 'Enter a full link starting with https://';
      }
    }
    return e;
  }

  /// Website payload: price in pence.
  Map<String, dynamic> toJson({required List<String> photoUrls, bool forCreate = true}) {
    final pounds = _num(price);
    return {
      'title': _opt(title) ?? 'Untitled item',
      'price': pounds != null && pounds >= 0 ? (pounds * 100).round() : 0,
      'category': ?_opt(category),
      'subcategory': ?_opt(subcategory),
      'condition': ?_opt(condition),
      'city': ?_opt(city),
      'region': ?_opt(region),
      'description': ?_opt(description),
      if (photoUrls.isNotEmpty) 'photos': photoUrls,
      'posterName': ?_opt(posterName),
      'contactPhone': ?_opt(contactPhone),
      'whatsAppNumber': ?_opt(whatsAppNumber),
      'linkUrl': ?_opt(linkUrl),
      'linkDisplayName': ?_opt(linkDisplayName),
      if (forCreate) 'approvalStatus': 'PENDING_REVIEW',
    };
  }

  MarketplaceDraft copyWith({
    String? title,
    String? price,
    String? category,
    String? subcategory,
    String? condition,
    String? city,
    String? region,
    String? description,
    String? posterName,
    String? contactPhone,
    String? whatsAppNumber,
    String? linkUrl,
    String? linkDisplayName,
    List<DraftPhoto>? photos,
  }) => MarketplaceDraft(
    title: title ?? this.title,
    price: price ?? this.price,
    category: category ?? this.category,
    subcategory: subcategory ?? this.subcategory,
    condition: condition ?? this.condition,
    city: city ?? this.city,
    region: region ?? this.region,
    description: description ?? this.description,
    posterName: posterName ?? this.posterName,
    contactPhone: contactPhone ?? this.contactPhone,
    whatsAppNumber: whatsAppNumber ?? this.whatsAppNumber,
    linkUrl: linkUrl ?? this.linkUrl,
    linkDisplayName: linkDisplayName ?? this.linkDisplayName,
    photos: photos ?? this.photos,
  );

  @override
  List<Object?> get props => [toJson(photoUrls: const []), photos];
}
