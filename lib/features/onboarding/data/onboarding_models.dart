import 'package:equatable/equatable.dart';

import '../../../core/network/json.dart';
import '../../platform_settings/data/public_settings.dart';

/// The backend's USER_INTERESTS with the website's labels and descriptions
/// (INTEREST_META in components/dashboard/overview/content.ts).
enum UserInterest {
  accommodation(
    'accommodation',
    'Accommodation',
    'Rooms, flats and student housing, with guidance on deposits and scams.',
    PlatformModule.accommodation,
  ),
  jobs('jobs', 'Jobs', 'Part-time and graduate roles from UK employers.', PlatformModule.jobs),
  airportPickup(
    'airport_pickup',
    'Airport pickup',
    'Connect with independent drivers for your arrival day.',
    PlatformModule.airportPickup,
  ),
  events('events', 'Events', 'Socials, meetups and community events across UK cities.', PlatformModule.events),
  marketplace(
    'marketplace',
    'Marketplace',
    'Buy and sell everyday items with students near you.',
    PlatformModule.marketplace,
  ),
  advisory(
    'advisory',
    'Advisers',
    'Legal, financial and career advisers who offer one-to-one help.',
    PlatformModule.advisory,
  ),
  localStores('local_stores', 'Local stores', 'Find shops and services near your campus.', PlatformModule.localStores),
  carRentals(
    'car_rentals',
    'Cars to rent or buy',
    'Browse cars from independent sellers and rental providers.',
    PlatformModule.carRentals,
  ),
  loans('loans', 'Money guides', 'Budgeting, banking, credit scores and scholarships explained.', PlatformModule.loans),
  referrals(
    'referrals',
    'Job referrals',
    'Referrals and careers support for part-time and graduate work.',
    PlatformModule.referrals,
  );

  const UserInterest(this.key, this.label, this.description, this.module);
  final String key;
  final String label;
  final String description;
  final PlatformModule module;

  static UserInterest? fromKey(String key) => values.where((i) => i.key == key).firstOrNull;
}

/// Cities and universities offered as suggestions (website: src/lib/cities.ts).
const Map<String, List<String>> kCityUniversities = {
  'London': [
    'University College London',
    'Imperial College London',
    "King's College London",
    'Queen Mary University of London',
  ],
  'Manchester': ['University of Manchester', 'Manchester Metropolitan University'],
  'Birmingham': ['University of Birmingham', 'Aston University', 'Birmingham City University'],
  'Leeds': ['University of Leeds', 'Leeds Beckett University'],
  'Glasgow': ['University of Glasgow', 'University of Strathclyde', 'Glasgow Caledonian University'],
  'Edinburgh': ['University of Edinburgh', 'Heriot-Watt University', 'Edinburgh Napier University'],
  'Liverpool': ['University of Liverpool', 'Liverpool John Moores University'],
  'Sheffield': ['University of Sheffield', 'Sheffield Hallam University'],
  'Nottingham': ['University of Nottingham', 'Nottingham Trent University'],
  'Coventry': ['University of Warwick', 'Coventry University'],
  'Leicester': ['University of Leicester', 'De Montfort University'],
  'Newcastle': ['Newcastle University', 'Northumbria University'],
  'Cardiff': ['Cardiff University', 'Cardiff Metropolitan University'],
  'Hatfield': ['University of Hertfordshire'],
};

final List<String> kUniversityOptions = (kCityUniversities.values.expand((u) => u).toSet().toList()..sort());
final List<String> kCityOptions = kCityUniversities.keys.toList();

String? cityForUniversity(String university) {
  final u = university.trim().toLowerCase();
  for (final e in kCityUniversities.entries) {
    if (e.value.any((name) => name.toLowerCase() == u)) return e.key;
  }
  return null;
}

/// The onboarding fields of GET /v1/users/me.
class OnboardingProfile extends Equatable {
  const OnboardingProfile({this.university, this.city, this.arrivalDate, this.interests = const [], this.completedAt});

  factory OnboardingProfile.fromJson(Map<String, dynamic> json) => OnboardingProfile(
    university: J.strOrNull(json['university']),
    city: J.strOrNull(json['city']),
    arrivalDate: J.date(json['arrivalDate']),
    interests: J.strings(json['interests']).map(UserInterest.fromKey).whereType<UserInterest>().toList(),
    completedAt: J.date(json['onboardingCompletedAt']),
  );

  final String? university;
  final String? city;
  final DateTime? arrivalDate;
  final List<UserInterest> interests;
  final DateTime? completedAt;

  bool get completed => completedAt != null;

  @override
  List<Object?> get props => [university, city, arrivalDate, interests, completedAt];
}

enum OnboardingStep {
  university('University', 'Where are you studying?', 'We use this to show housing and events near your campus.'),
  city('City', 'Which city will you live in?', 'We will show listings and local stores there first.'),
  arrival(
    'Arrival',
    'When do you arrive in the UK?',
    'Optional. Already in the UK? Choose the day you arrived.',
  ),
  interests('Interests', 'What do you need help with?', 'Pick as many as you like. We will suggest these first.'),
  review(
    'Summary',
    'Check your details',
    'Edit anything before you finish. You can change these later from your overview.',
  );

  const OnboardingStep(this.label, this.title, this.hint);
  final String label;
  final String title;
  final String hint;

  static OnboardingStep? fromQuery(String? v) => const {
    'study': university,
    'university': university,
    'city': city,
    'arrival': arrival,
    'interests': interests,
  }[v];
}

enum OnboardingField { university, city, arrivalDate, interests }

const int kUniversityMax = 200;
const int kCityMax = 100;
const int _arrivalYearsBack = 5;
const int _arrivalYearsAhead = 2;

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime earliestArrival(DateTime today) => DateTime(today.year - _arrivalYearsBack, today.month, today.day);
DateTime latestArrival(DateTime today) => DateTime(today.year + _arrivalYearsAhead, today.month, today.day);

/// The wizard's answers (website: OnboardingValues).
class OnboardingValues extends Equatable {
  const OnboardingValues({this.university = '', this.city = '', this.arrivalDate, this.interests = const []});

  factory OnboardingValues.fromProfile(OnboardingProfile p) => OnboardingValues(
    university: p.university ?? '',
    city: p.city ?? '',
    arrivalDate: p.arrivalDate == null ? null : dayOnly(p.arrivalDate!.toUtc()),
    interests: p.interests,
  );

  final String university;
  final String city;
  final DateTime? arrivalDate;
  final List<UserInterest> interests;

  OnboardingValues copyWith({String? university, String? city, DateTime? arrivalDate, List<UserInterest>? interests}) =>
      OnboardingValues(
        university: university ?? this.university,
        city: city ?? this.city,
        arrivalDate: arrivalDate ?? this.arrivalDate,
        interests: interests ?? this.interests,
      );

  /// The website's validateField messages.
  String? errorFor(OnboardingField field, DateTime today) {
    switch (field) {
      case OnboardingField.university:
        final v = university.trim();
        if (v.isEmpty) return 'Enter your university.';
        if (v.length > kUniversityMax) return 'Keep it under $kUniversityMax characters.';
        return null;
      case OnboardingField.city:
        final v = city.trim();
        if (v.isEmpty) return 'Enter the city you will live in.';
        if (v.length > kCityMax) return 'Keep it under $kCityMax characters.';
        return null;
      case OnboardingField.arrivalDate:
        final d = arrivalDate;
        if (d == null) return null;
        if (d.isBefore(earliestArrival(today))) return 'Choose a date within the last $_arrivalYearsBack years.';
        if (d.isAfter(latestArrival(today))) return 'Choose a date within the next $_arrivalYearsAhead years.';
        return null;
      case OnboardingField.interests:
        return interests.isEmpty ? 'Pick at least one thing you need help with.' : null;
    }
  }

  static const Map<OnboardingStep, List<OnboardingField>> stepFields = {
    OnboardingStep.university: [OnboardingField.university],
    OnboardingStep.city: [OnboardingField.city],
    OnboardingStep.arrival: [OnboardingField.arrivalDate],
    OnboardingStep.interests: [OnboardingField.interests],
    OnboardingStep.review: OnboardingField.values,
  };

  Map<OnboardingField, String> errorsFor(OnboardingStep step, DateTime today) => {
    for (final f in stepFields[step]!) f: ?errorFor(f, today),
  };

  OnboardingStep? firstInvalidStep(DateTime today) {
    for (final s in [OnboardingStep.university, OnboardingStep.city, OnboardingStep.arrival, OnboardingStep.interests]) {
      if (errorsFor(s, today).isNotEmpty) return s;
    }
    return null;
  }

  /// PATCH body: only valid answers are sent (website: buildOnboardingPayload).
  Map<String, dynamic> toPayload(DateTime today, {required bool completed}) => {
    if (errorFor(OnboardingField.university, today) == null) 'university': university.trim(),
    if (errorFor(OnboardingField.city, today) == null) 'city': city.trim(),
    if (arrivalDate != null && errorFor(OnboardingField.arrivalDate, today) == null)
      'arrivalDate': '${arrivalDate!.toIso8601String().substring(0, 10)}T12:00:00.000Z',
    if (errorFor(OnboardingField.interests, today) == null) 'interests': [for (final i in interests) i.key],
    if (completed) 'completed': true,
  };

  @override
  List<Object?> get props => [university, city, arrivalDate, interests];
}
