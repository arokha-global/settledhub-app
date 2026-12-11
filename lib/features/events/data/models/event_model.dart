import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';
import '../../../../core/utils/formatters.dart';
import '../../../accommodation/data/models/accommodation_model.dart';

/// Event categories: API value -> website label (EventsPageClient EVENT_CATEGORIES).
const Map<String, String> kEventCategories = {
  'CULTURAL': 'Cultural',
  'NETWORKING': 'Networking',
  'ACADEMIC': 'Academic',
  'SOCIAL': 'Social',
  'SPORTS': 'Sports',
  'RELIGIOUS': 'Religious',
  'FOOD_DRINK': 'Food & Drink',
  'CAREER_FAIR': 'Career Fair',
};

/// City filter options on the website's events page (UK_CITIES).
const List<String> kEventCities = [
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

const Map<String, String> kEventSorts = {
  'date_asc': 'Date (soonest first)',
  'date_desc': 'Date (latest first)',
  'title_asc': 'Title (A–Z)',
  'title_desc': 'Title (Z–A)',
};

class EventLink extends Equatable {
  const EventLink(this.url, this.label);
  final Uri url;
  final String label;

  @override
  List<Object?> get props => [url, label];
}

/// An event (schemas/event.schema.ts). [pricePence] is in pence; [date] is a calendar day.
class EventItem extends Equatable {
  const EventItem({
    required this.id,
    this.ownerId,
    required this.title,
    this.category,
    this.description,
    this.bannerImage,
    this.date,
    this.endDate,
    this.time,
    this.duration,
    this.ageLimit,
    this.venue,
    this.city,
    this.isOnline = false,
    this.capacity,
    this.isFree = true,
    this.ticketPriceOnwards = false,
    this.pricePence,
    this.contactPhone,
    this.whatsAppNumber,
    this.links = const [],
    this.organiserName,
    this.hostName,
    this.hostAvatar,
    this.alcoholServed = false,
  });

  final String id;

  /// Listing owner's user id (populated or plain `userId`), for Message the owner.
  final String? ownerId;
  final String title;
  final String? category;
  final String? description;
  final String? bannerImage;
  final DateTime? date;
  final DateTime? endDate;
  final String? time;
  final String? duration;
  final int? ageLimit;
  final String? venue;
  final String? city;
  final bool isOnline;
  final int? capacity;
  final bool isFree;
  final bool ticketPriceOnwards;
  final int? pricePence;
  final String? contactPhone;
  final String? whatsAppNumber;
  final List<EventLink> links;
  final String? organiserName;
  final String? hostName;
  final String? hostAvatar;
  final bool alcoholServed;

  String get categoryLabel => kEventCategories[category?.toUpperCase()] ?? Formatters.label(category);

  /// Website: "Free", "£5.00", "£5.00 onwards", or "Price TBA" when a paid event has no price.
  String get priceLabel {
    if (isFree) return 'Free';
    if (pricePence == null) return 'Price TBA';
    return '${Formatters.pence2(pricePence)}${ticketPriceOnwards ? ' onwards' : ''}';
  }

  String get whereLabel {
    if (isOnline) return 'Online Event';
    return [venue, city].whereType<String>().join(', ');
  }

  /// "12 Dec 2026, 7:00 PM" — the date with the organiser's free-text time.
  String get whenLabel => [if (date != null) Formatters.date(date), ?time].join(', ');

  bool get hasPassesInfo => contactPhone != null || whatsAppUri != null || links.isNotEmpty;

  Uri? get whatsAppUri {
    final digits = whatsAppNumber?.replaceAll(RegExp(r'\D'), '') ?? '';
    return digits.isEmpty ? null : Uri.parse('https://wa.me/$digits');
  }

  /// Organiser shown on the website: the posting user's name.
  String get organiserLabel => hostName ?? organiserName ?? 'Organiser';

  static Uri? _uri(String? raw) {
    final s = raw?.trim();
    if (s == null || s.isEmpty) return null;
    final uri = Uri.tryParse(s.startsWith('http') ? s : 'https://$s');
    return uri == null || uri.host.isEmpty ? null : uri;
  }

  factory EventItem.fromJson(Map<String, dynamic> json) {
    final host = json['userId'] is Map ? J.map(json['userId']) : const <String, dynamic>{};
    final banner = J.strOrNull(json['bannerImage']);
    final links = <EventLink>[];
    for (final n in [1, 2, 3]) {
      final url = _uri(J.strOrNull(json['link${n}Url']));
      if (url != null) links.add(EventLink(url, J.strOrNull(json['link${n}DisplayName']) ?? url.toString()));
    }
    final age = J.integer(json['ageLimit']);
    final capacity = J.integer(json['capacity']);
    return EventItem(
      id: J.id(json['_id'] ?? json['id']),
      ownerId: J.refId(json['userId']),
      title: J.str(json['title'], 'Untitled event'),
      category: J.strOrNull(json['category']),
      description: J.strOrNull(json['description']),
      bannerImage: banner == null ? null : Accommodation.resolveUrl(banner),
      date: J.dateOnly(json['date']),
      endDate: J.dateOnly(json['endDate']),
      time: J.strOrNull(json['time']),
      duration: J.strOrNull(json['duration']),
      ageLimit: age > 0 ? age : null,
      venue: J.strOrNull(json['venue']),
      city: J.strOrNull(json['city']),
      isOnline: J.boolean(json['isOnline']),
      capacity: capacity > 0 ? capacity : null,
      isFree: J.boolean(json['isFree'], true),
      ticketPriceOnwards: J.boolean(json['ticketPriceOnwards']),
      pricePence: J.dblOrNull(json['price'])?.round(),
      contactPhone: J.strOrNull(json['contactPhone']),
      whatsAppNumber: J.strOrNull(json['whatsAppNumber']),
      links: links,
      organiserName: J.strOrNull(json['organiserName']),
      hostName: J.strOrNull(host['name']),
      hostAvatar: J.strOrNull(host['avatar']),
      alcoholServed: J.boolean(json['alcoholServed']),
    );
  }

  @override
  List<Object?> get props => [id, title, date, time, pricePence, isFree, links];
}

/// Filters for GET /v1/events (events.service.ts findAll).
class EventFilters extends Equatable {
  const EventFilters({
    this.search,
    this.category,
    this.city,
    this.freeOnly = false,
    this.onlineOnly = false,
    this.dateFrom,
    this.dateTo,
    this.sort = 'date_asc',
  });

  final String? search;
  final String? category;
  final String? city;
  final bool freeOnly;
  final bool onlineOnly;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String sort;

  int get activeCount =>
      (city != null ? 1 : 0) +
      (freeOnly ? 1 : 0) +
      (onlineOnly ? 1 : 0) +
      (dateFrom != null || dateTo != null ? 1 : 0) +
      (sort != 'date_asc' ? 1 : 0);

  bool get isEmpty => (search?.isEmpty ?? true) && category == null && activeCount == 0;

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// The backend drops its "upcoming only" rule once any date bound is sent,
  /// so a "to" date alone is paired with today as the "from" date.
  Map<String, dynamic> toQuery({DateTime? today}) {
    final from = dateFrom ?? (dateTo != null ? (today ?? DateTime.now()) : null);
    return {
      'search': (search?.isEmpty ?? true) ? null : search,
      'category': category,
      'city': city,
      'freeOnly': freeOnly ? 'true' : null,
      'onlineOnly': onlineOnly ? 'true' : null,
      'dateFrom': from == null ? null : _day(from),
      'dateTo': dateTo == null ? null : _day(dateTo!),
      'sort': sort,
    };
  }

  EventFilters copyWith({String? search, String? category, bool clearCategory = false}) => EventFilters(
    search: search ?? this.search,
    category: clearCategory ? null : (category ?? this.category),
    city: city,
    freeOnly: freeOnly,
    onlineOnly: onlineOnly,
    dateFrom: dateFrom,
    dateTo: dateTo,
    sort: sort,
  );

  /// Replaces the sheet-controlled filters, keeping search and category.
  EventFilters withSheet({
    required String? city,
    required bool freeOnly,
    required bool onlineOnly,
    required DateTime? dateFrom,
    required DateTime? dateTo,
    required String sort,
  }) => EventFilters(
    search: search,
    category: category,
    city: city,
    freeOnly: freeOnly,
    onlineOnly: onlineOnly,
    dateFrom: dateFrom,
    dateTo: dateTo,
    sort: sort,
  );

  @override
  List<Object?> get props => [search, category, city, freeOnly, onlineOnly, dateFrom, dateTo, sort];
}
