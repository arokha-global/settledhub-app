import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/json.dart';
import 'accommodation_model.dart';

/// UK places the partner feed can be asked for (website: lib/accommodation-partner-filters.ts).
const List<String> _ukPlaces = [
  'london', 'manchester', 'birmingham', 'leeds', 'glasgow', 'edinburgh', 'bristol', 'liverpool', 'newcastle',
  'nottingham', 'sheffield', 'coventry', 'leicester', 'cardiff', 'belfast', 'oxford', 'cambridge', 'reading',
  'brighton', 'southampton', 'portsmouth', 'york', 'bath', 'durham', 'aberdeen', 'dundee', 'swansea', 'hull',
  'plymouth', 'exeter', 'norwich', 'wolverhampton', 'derby', 'bradford', 'luton', 'watford', 'kingston', 'croydon',
  'stratford', 'canary wharf', 'milton keynes', //
];

/// The feed only takes a place name; anything else browses London and is matched on the phone.
String partnerLocationFor(AccommodationFilters filters) {
  for (final text in [filters.city, filters.search]) {
    final t = (text ?? '').trim().toLowerCase();
    if (t.isEmpty) continue;
    for (final place in _ukPlaces) {
      if (RegExp('\\b${RegExp.escape(place)}\\b').hasMatch(t)) return place;
    }
  }
  return 'london';
}

String _price(double? amount, String currency, String duration) {
  if (amount == null) return 'Price on request';
  final symbol = switch (currency.toLowerCase()) {
    'pound' || 'gbp' => '£',
    'dollar' || 'usd' => r'$',
    'euro' || 'eur' => '€',
    _ => '$currency ',
  };
  final per = switch (duration.toLowerCase()) {
    'weekly' => '/week',
    'monthly' => '/month',
    'yearly' => '/year',
    'daily' => '/day',
    _ => '',
  };
  return '$symbol${NumberFormat('#,##0.##', 'en_GB').format(amount)}$per';
}

String? _range(dynamic raw) {
  final m = J.map(raw);
  final min = m['min'], max = m['max'];
  if (min == null) return null;
  return max != null && max != min ? '$min–$max' : '$min';
}

/// One room type in a partner residence.
class PartnerRoom extends Equatable {
  const PartnerRoom({
    required this.id,
    required this.name,
    required this.priceLabel,
    this.availableFrom,
    this.available = true,
  });

  final int id;
  final String name;
  final String priceLabel;
  final String? availableFrom;
  final bool available;

  factory PartnerRoom.fromJson(Map<String, dynamic> json) => PartnerRoom(
    id: J.integer(json['id']),
    name: J.str(json['name'], 'Room'),
    priceLabel: _price(J.dblOrNull(json['priceFrom']), J.str(json['currency'], 'pound'), J.str(json['duration'])),
    availableFrom: J.strOrNull(json['availableFrom']),
    available: J.boolean(json['available']),
  );

  @override
  List<Object?> get props => [id, name, priceLabel, availableFrom, available];
}

/// A partner (Amber) student residence: GET /v1/amber/inventories.
class PartnerHome extends Equatable {
  const PartnerHome({
    required this.id,
    required this.name,
    this.locationName = '',
    this.imageUrls = const [],
    this.priceFrom,
    this.priceTo,
    this.currency = 'pound',
    this.duration = 'weekly',
    this.deposit,
    this.bedrooms,
    this.bathrooms,
    this.maxBedrooms,
    this.roomTypeCount = 0,
    this.amenities = const [],
    this.billsIncluded = const [],
    this.searchText = '',
    this.partnerLink,
    this.rooms = const [],
    this.browseLocation = 'london',
    this.browsePage = 1,
  });

  final int id;
  final String name;
  final String locationName;
  final List<String> imageUrls;
  final double? priceFrom;
  final double? priceTo;
  final String currency;
  final String duration;
  final double? deposit;
  final String? bedrooms;
  final String? bathrooms;
  final int? maxBedrooms;
  final int roomTypeCount;
  final List<String> amenities;
  final List<String> billsIncluded;
  final String searchText;
  final String? partnerLink;
  final List<PartnerRoom> rooms;

  /// Where this home was found: the feed has no lookup by id, so the detail request repeats them.
  final String browseLocation;
  final int browsePage;

  String? get coverImage => imageUrls.isEmpty ? null : imageUrls.first;

  String get priceLabel {
    final price = _price(priceFrom, currency, duration);
    return priceFrom != null && priceTo != null && priceTo != priceFrom ? 'From $price' : price;
  }

  String? get depositLabel => deposit == null ? null : _price(deposit, currency, '');

  double? get weeklyPrice => switch (duration.toLowerCase()) {
    _ when priceFrom == null => null,
    'monthly' => priceFrom! * 12 / 52,
    'yearly' => priceFrom! / 52,
    'daily' => priceFrom! * 7,
    _ => priceFrom,
  };

  factory PartnerHome.fromJson(Map<String, dynamic> json, {String location = 'london', int page = 1}) {
    final images = J.strings(json['images']);
    final thumbnail = J.strOrNull(json['thumbnail']);
    final beds = J.map(json['bedrooms']);
    final maxBeds = beds['max'] ?? beds['min'];
    return PartnerHome(
      id: J.integer(json['id']),
      name: J.str(json['name'], 'Student accommodation'),
      locationName: J.str(json['locationName']),
      imageUrls: {?thumbnail, ...images}.toList(),
      priceFrom: J.dblOrNull(json['priceFrom']),
      priceTo: J.dblOrNull(json['priceTo']),
      currency: J.str(json['currency'], 'pound'),
      duration: J.str(json['duration'], 'weekly'),
      deposit: J.dblOrNull(json['deposit']),
      bedrooms: _range(json['bedrooms']),
      bathrooms: _range(json['bathrooms']),
      maxBedrooms: maxBeds == null ? null : J.integer(maxBeds),
      roomTypeCount: J.integer(json['roomTypeCount']),
      amenities: J.strings(json['amenities']),
      billsIncluded: J.strings(json['billsIncluded']),
      searchText: J.str(json['searchText']).toLowerCase(),
      partnerLink: J.strOrNull(json['partnerLink']),
      rooms: J.maps(json['rooms']).map(PartnerRoom.fromJson).toList(),
      browseLocation: location,
      browsePage: page,
    );
  }

  /// Filters the feed cannot apply. Homes without a price or bedroom count stay visible, as on the website.
  bool matches(AccommodationFilters f) {
    final haystack = '${name.toLowerCase()} ${locationName.toLowerCase()} $searchText';
    for (final text in [f.search, f.city]) {
      final q = (text ?? '').trim().toLowerCase();
      if (q.isNotEmpty && q != browseLocation && !haystack.contains(q)) return false;
    }
    final price = weeklyPrice;
    if (price != null) {
      if (f.minRent != null && price < f.minRent!) return false;
      if (f.maxRent != null && price > f.maxRent!) return false;
    }
    return f.bedrooms == null || maxBedrooms == null || maxBedrooms! >= f.bedrooms!;
  }

  @override
  List<Object?> get props => [id, name, priceFrom, browseLocation, browsePage];
}
