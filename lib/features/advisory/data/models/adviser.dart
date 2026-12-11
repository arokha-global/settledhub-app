import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';

/// Directory tabs. Financial and Immigration are both category FINANCIAL, split by finSubType.
enum AdviserKind {
  legal('Legal advisory', 'Legal Adviser', '/hr', 40, 200, 'No advisors match your filters'),
  financial('Financial', 'Financial Adviser', '/session', 25, 150, 'No financial advisors match your filters.'),
  immigration('Immigration', 'Immigration Adviser', '/session', 25, 150, 'No immigration advisors match your filters.'),
  career('Career advisory', 'Career Mentor', '/session', 20, 100, 'No mentors match your filters');

  const AdviserKind(this.tab, this.label, this.rateSuffix, this.minRate, this.maxRate, this.emptyMessage);
  final String tab;
  final String label;
  final String rateSuffix;
  final int minRate;
  final int maxRate;
  final String emptyMessage;

  /// Website filter-sheet language options (career has no Malayalam).
  List<String> get languages => this == career ? kAdviserLanguages.sublist(0, 8) : kAdviserLanguages;

  /// Website query values: ?type=legal|financial|career and finTab=financial|immigration.
  static AdviserKind fromQuery(String? type, [String? finTab]) => switch (type) {
    'financial' => finTab == 'immigration' ? immigration : financial,
    'immigration' => immigration,
    'career' => career,
    _ => legal,
  };
}

const List<String> kAdviserLanguages = [
  'English',
  'Hindi',
  'Tamil',
  'Telugu',
  'Bengali',
  'Gujarati',
  'Punjabi',
  'Urdu',
  'Malayalam',
];

const List<String> kAdviserCities = [
  'London',
  'Manchester',
  'Birmingham',
  'Edinburgh',
  'Leeds',
  'Glasgow',
  'Bristol',
  'Nottingham',
  'Coventry',
  'Sheffield',
];

const List<String> kSessionModes = ['Video Call', 'Phone Call', 'In-Person'];

/// An ACTIVE adviser profile (GET /v1/advisers, GET /v1/advisers/:id).
class Adviser extends Equatable {
  const Adviser({
    required this.id,
    this.ownerId,
    required this.displayName,
    required this.professionalRole,
    required this.category,
    this.finSubType,
    this.profilePhoto,
    this.firmName,
    this.isIndependent = false,
    this.city = '',
    this.district,
    this.region,
    this.industry,
    this.languages = const [],
    this.specialisms = const [],
    this.sessionModes = const [],
    this.ratePounds = 0,
    this.contactEmail,
    this.contactPhone,
    this.experience,
    this.oiscLevel,
    this.verified = false,
  });

  factory Adviser.fromJson(Map<String, dynamic> j) => Adviser(
    id: J.id(j['_id'] ?? j['id']),
    ownerId: J.refId(j['userId']),
    displayName: J.str(j['displayName'], 'Adviser'),
    professionalRole: J.str(j['professionalRole']),
    category: J.str(j['category']).toUpperCase(),
    finSubType: J.strOrNull(j['finSubType'])?.toUpperCase(),
    profilePhoto: J.strOrNull(j['profilePhoto']),
    firmName: J.strOrNull(j['firmName']),
    isIndependent: J.boolean(j['isIndependent']),
    city: J.str(j['city']),
    district: J.strOrNull(j['district']),
    region: J.strOrNull(j['region']),
    industry: J.strOrNull(j['industry']),
    languages: J.strings(j['languages']),
    specialisms: J.strings(j['specialisms']),
    sessionModes: J.strings(j['sessionModes']),
    ratePounds: J.dbl(j['ratePounds']),
    contactEmail: J.strOrNull(j['contactEmail']),
    contactPhone: J.strOrNull(j['contactPhone']),
    experience: J.strOrNull(j['experience']),
    oiscLevel: J.strOrNull(j['oiscLevel']),
    verified: J.boolean(j['verified']),
  );

  final String id;

  /// Listing owner's user id (populated or plain `userId`), for Message the owner.
  final String? ownerId;
  final String displayName;
  final String professionalRole;
  final String category;
  final String? finSubType;
  final String? profilePhoto;
  final String? firmName;
  final bool isIndependent;
  final String city;
  final String? district;
  final String? region;
  final String? industry;
  final List<String> languages;
  final List<String> specialisms;
  final List<String> sessionModes;

  /// Pounds, per hour for legal advisers and per session for the rest.
  final double ratePounds;

  /// Only on the detail response; the list API leaves contact details out.
  final String? contactEmail;
  final String? contactPhone;
  final String? experience;
  final String? oiscLevel;
  final bool verified;

  AdviserKind? get kind => switch (category) {
    'LEGAL' => AdviserKind.legal,
    'CAREER' => AdviserKind.career,
    'FINANCIAL' => finSubType == 'IMMIGRATION' ? AdviserKind.immigration : AdviserKind.financial,
    _ => null,
  };

  String get categoryLabel => kind?.label ?? 'Adviser';

  String get rateLabel {
    final r = ratePounds == ratePounds.roundToDouble() ? ratePounds.toInt().toString() : ratePounds.toStringAsFixed(2);
    return '£$r${kind?.rateSuffix ?? '/session'}';
  }

  /// Website formatAdviserPublicLocation: district, city, region.
  String get locationLabel {
    final parts = [district, city, region].map((s) => (s ?? '').trim()).where((s) => s.isNotEmpty).toList();
    return parts.join(', ');
  }

  String get firmLabel => isIndependent
      ? 'Independent Adviser'
      : (firmName?.trim().isNotEmpty ?? false)
      ? firmName!
      : 'Firm not listed';

  @override
  List<Object?> get props => [id, displayName, category, finSubType, ratePounds, contactEmail, verified];
}

/// The website's client-side directory filters (all must match; "All ..." means no filter).
class AdviserFilters extends Equatable {
  const AdviserFilters({
    this.kind = AdviserKind.legal,
    this.search = '',
    this.language,
    this.mode,
    this.city,
    this.maxRate,
  });

  final AdviserKind kind;
  final String search;
  final String? language;
  final String? mode;
  final String? city;

  /// Null, or at/over the kind's cap, means no price filter.
  final int? maxRate;

  bool matches(Adviser a) {
    if (a.kind != kind) return false;
    if (language != null && !a.languages.contains(language)) return false;
    if (mode != null && !a.sessionModes.contains(mode)) return false;
    if (city != null && a.city != city) return false;
    if (maxRate != null && maxRate! < kind.maxRate && a.ratePounds > maxRate!) return false;
    final q = search.trim().toLowerCase();
    if (q.isNotEmpty) {
      final hay = [
        a.displayName,
        a.professionalRole,
        a.firmName ?? '',
        a.industry ?? '',
        ...a.specialisms,
      ].join(' ').toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }

  int get activeCount =>
      [language, mode, city].where((v) => v != null).length + (maxRate != null && maxRate! < kind.maxRate ? 1 : 0);

  /// Switching tab keeps only the search, like the website resetting the panel.
  AdviserFilters withKind(AdviserKind k) => AdviserFilters(kind: k, search: search);

  AdviserFilters cleared() => AdviserFilters(kind: kind, search: search);

  AdviserFilters copyWith({String? search}) => AdviserFilters(
    kind: kind,
    search: search ?? this.search,
    language: language,
    mode: mode,
    city: city,
    maxRate: maxRate,
  );

  @override
  List<Object?> get props => [kind, search, language, mode, city, maxRate];
}
