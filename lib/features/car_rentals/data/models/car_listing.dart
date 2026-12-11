import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/json.dart';
import '../../../../core/utils/formatters.dart';
import '../../../accommodation/data/models/accommodation_model.dart';

/// Website "Listing Type" toggle. `buy` is labelled "Sell" on the website.
enum CarMode {
  rent('Rent'),
  buy('Sell'),
  both('Both');

  const CarMode(this.label);
  final String label;
}

/// City options on the website's car page (UK_CITIES).
const List<String> kCarCities = [
  'London',
  'Manchester',
  'Birmingham',
  'Leeds',
  'Edinburgh',
  'Glasgow',
  'Bristol',
  'Sheffield',
  'Newcastle',
  'Nottingham',
  'Coventry',
  'Leicester',
];

const Map<String, String> kCarTransmissions = {'AUTOMATIC': 'Automatic', 'MANUAL': 'Manual'};
const Map<String, String> kCarFuelTypes = {
  'PETROL': 'Petrol',
  'DIESEL': 'Diesel',
  'ELECTRIC': 'Electric',
  'HYBRID': 'Hybrid',
};
const List<int> kCarSeatOptions = [2, 4, 5, 7];
const Map<String, String> kCarSorts = {
  'newest': 'Newest first',
  'price_asc': 'Price: Low to High',
  'price_desc': 'Price: High to Low',
  'year_desc': 'Year: Newest',
};

/// Slider caps on the website (pounds). At the cap the filter is off.
const int kCarMaxDailyPounds = 200;
const int kCarMaxBuyPounds = 15000;
const int kCarMaxMileage = 150000;

/// A car for rent or sale (schemas/car-listing.schema.ts). Prices and deposit are in pence.
class CarListing extends Equatable {
  const CarListing({
    required this.id,
    this.ownerId,
    this.listingType,
    this.make = '',
    this.model = '',
    this.year,
    this.colour,
    this.transmission,
    this.seats,
    this.fuelType,
    this.mileage,
    this.motExpiry,
    this.pricePerDayPence,
    this.depositPence,
    this.buyPricePence,
    this.isNegotiable = false,
    this.photos = const [],
    this.city,
    this.district,
    this.region,
    this.postcode,
    this.description,
    this.registrationNumber,
    this.contactEmail,
    this.contactPhone,
    this.isAvailable = true,
    this.partnerVerified = false,
    this.sellerName,
    this.sellerAvatar,
    this.sellerCity,
    this.createdAt,
  });

  final String id;

  /// Listing owner's user id (populated or plain `userId`), for Message the owner.
  final String? ownerId;
  final String? listingType;
  final String make;
  final String model;
  final int? year;
  final String? colour;
  final String? transmission;
  final int? seats;
  final String? fuelType;
  final int? mileage;
  final DateTime? motExpiry;
  final int? pricePerDayPence;
  final int? depositPence;
  final int? buyPricePence;
  final bool isNegotiable;
  final List<String> photos;
  final String? city;
  final String? district;
  final String? region;
  final String? postcode;
  final String? description;
  final String? registrationNumber;
  final String? contactEmail;
  final String? contactPhone;
  final bool isAvailable;
  final bool partnerVerified;
  final String? sellerName;
  final String? sellerAvatar;
  final String? sellerCity;
  final DateTime? createdAt;

  static final NumberFormat _int = NumberFormat.decimalPattern('en_GB');

  /// Website isRentListing: listing type first, else a daily price means rental.
  bool get isRent {
    final t = listingType?.toUpperCase();
    if (t == 'RENT') return true;
    if (t == 'BUY') return false;
    return (pricePerDayPence ?? 0) > 0;
  }

  String get title => '${year ?? ''} $make $model'.trim();

  /// Detail-page heading on the website: "Make Model (Year)".
  String get detailTitle => year == null ? '$make $model'.trim() : '$make $model ($year)';

  static String _pounds(int pence) => '£${_int.format((pence / 100).round())}';

  String get priceLabel {
    if (isRent) return (pricePerDayPence ?? 0) > 0 ? '${_pounds(pricePerDayPence!)}/day' : 'Price on request';
    return (buyPricePence ?? 0) > 0 ? _pounds(buyPricePence!) : 'Price on request';
  }

  String? get depositLabel => depositPence == null ? null : _pounds(depositPence!);

  String? get mileageLabel => mileage == null ? null : '${_int.format(mileage)} miles';

  String? get transmissionLabel =>
      transmission == null ? null : kCarTransmissions[transmission!.toUpperCase()] ?? Formatters.label(transmission);

  String? get fuelLabel =>
      fuelType == null ? null : kCarFuelTypes[fuelType!.toUpperCase()] ?? Formatters.label(fuelType);

  String get locationLabel {
    final full = [district, city, region, postcode].whereType<String>().join(', ');
    return full.isEmpty ? '—' : full;
  }

  String get sellerLabel => sellerName ?? 'Seller';

  bool get hasContact => contactEmail != null || contactPhone != null;

  String? get coverPhoto => photos.isEmpty ? null : photos.first;

  factory CarListing.fromJson(Map<String, dynamic> json) {
    final seller = json['userId'] is Map ? J.map(json['userId']) : const <String, dynamic>{};
    int? posInt(dynamic v) => J.dblOrNull(v)?.round();

    return CarListing(
      id: J.id(json['_id'] ?? json['id']),
      ownerId: J.refId(json['userId']),
      listingType: J.strOrNull(json['listingType']),
      make: J.str(json['make']),
      model: J.str(json['model']),
      year: posInt(json['year']),
      colour: J.strOrNull(json['colour']),
      transmission: J.strOrNull(json['transmission']),
      seats: posInt(json['seats']),
      fuelType: J.strOrNull(json['fuelType']),
      mileage: posInt(json['mileage']),
      motExpiry: J.dateOnly(json['motExpiry']),
      pricePerDayPence: posInt(json['pricePerDay']),
      depositPence: posInt(json['depositAmount']),
      buyPricePence: posInt(json['buyPrice']),
      isNegotiable: J.boolean(json['isNegotiable']),
      photos: J.strings(json['photos']).map(Accommodation.resolveUrl).toList(),
      city: J.strOrNull(json['city']),
      district: J.strOrNull(json['district']),
      region: J.strOrNull(json['region']),
      postcode: J.strOrNull(json['postcode']),
      description: J.strOrNull(json['description']),
      registrationNumber: J.strOrNull(json['registrationNumber']),
      contactEmail: J.strOrNull(json['contactEmail']),
      contactPhone: J.strOrNull(json['contactPhone']),
      isAvailable: J.boolean(json['isAvailable'], true),
      partnerVerified: J.boolean(json['partnerVerified']),
      sellerName: J.strOrNull(seller['name']),
      sellerAvatar: J.strOrNull(seller['avatar']),
      sellerCity: J.strOrNull(seller['city']),
      createdAt: J.date(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [id, make, model, year, pricePerDayPence, buyPricePence, photos];
}

/// Filters for GET /v1/car-rentals. Price caps are pounds here and pence on the wire.
class CarFilters extends Equatable {
  const CarFilters({
    this.mode = CarMode.rent,
    this.search,
    this.city,
    this.transmission,
    this.fuelType,
    this.seats,
    this.sort = 'newest',
    this.maxDailyPounds,
    this.maxBuyPounds,
    this.yearMin,
    this.yearMax,
    this.maxMileage,
    this.motValid = false,
  });

  final CarMode mode;
  final String? search;
  final String? city;
  final String? transmission;
  final String? fuelType;
  final int? seats;
  final String sort;
  final int? maxDailyPounds;
  final int? maxBuyPounds;
  final int? yearMin;
  final int? yearMax;
  final int? maxMileage;
  final bool motValid;

  /// Rent-only and buy-only filters apply in their own mode. In "Both" the
  /// backend would AND them and hide every listing of the other type.
  bool get _rentFilters => mode == CarMode.rent;
  bool get _buyFilters => mode == CarMode.buy;

  int get activeCount => [
    city,
    transmission,
    fuelType,
    seats,
    if (_rentFilters) maxDailyPounds,
    if (_buyFilters) ...[maxBuyPounds, yearMin ?? yearMax, maxMileage, motValid ? true : null],
    sort != 'newest' ? sort : null,
  ].whereType<Object>().length;

  bool get isEmpty => (search?.isEmpty ?? true) && activeCount == 0;

  Map<String, dynamic> toQuery() => {
    'listingType': mode == CarMode.both ? null : mode.name,
    'search': (search?.isEmpty ?? true) ? null : search,
    'city': city,
    'transmission': transmission,
    'fuelType': fuelType,
    'seats': seats,
    'sort': sort,
    if (_rentFilters) 'maxPricePerDay': maxDailyPounds == null ? null : maxDailyPounds! * 100,
    if (_buyFilters) ...{
      'maxBuyPrice': maxBuyPounds == null ? null : maxBuyPounds! * 100,
      'yearMin': yearMin,
      'yearMax': yearMax,
      'maxMileage': maxMileage,
      'motValid': motValid ? 'true' : null,
    },
  };

  CarFilters copyWith({
    CarMode? mode,
    String? search,
    String? city,
    String? transmission,
    String? fuelType,
    int? seats,
    String? sort,
    int? maxDailyPounds,
    int? maxBuyPounds,
    int? yearMin,
    int? yearMax,
    int? maxMileage,
    bool? motValid,
  }) => CarFilters(
    mode: mode ?? this.mode,
    search: search ?? this.search,
    city: city ?? this.city,
    transmission: transmission ?? this.transmission,
    fuelType: fuelType ?? this.fuelType,
    seats: seats ?? this.seats,
    sort: sort ?? this.sort,
    maxDailyPounds: maxDailyPounds ?? this.maxDailyPounds,
    maxBuyPounds: maxBuyPounds ?? this.maxBuyPounds,
    yearMin: yearMin ?? this.yearMin,
    yearMax: yearMax ?? this.yearMax,
    maxMileage: maxMileage ?? this.maxMileage,
    motValid: motValid ?? this.motValid,
  );

  /// The website's "Clear all": keeps the listing type and search text.
  CarFilters cleared() => CarFilters(mode: mode, search: search);

  @override
  List<Object?> get props => [
    mode,
    search,
    city,
    transmission,
    fuelType,
    seats,
    sort,
    maxDailyPounds,
    maxBuyPounds,
    yearMin,
    yearMax,
    maxMileage,
    motValid,
  ];
}
