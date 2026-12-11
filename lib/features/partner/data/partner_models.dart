import 'package:equatable/equatable.dart';

import '../../../core/network/json.dart';

const Map<String, String> kPartnerTypeLabels = {
  'landlord': 'Landlord',
  'employer': 'Employer',
  'pickup_driver': 'Airport pickup driver',
  'event_organiser': 'Event organiser',
  'adviser': 'Adviser',
  'store': 'Store',
};

const Map<String, String> kApplicationStatusLabels = {
  'draft': 'Draft',
  'submitted': 'Under review',
  'more_info_requested': 'More information needed',
  'approved': 'Approved',
  'rejected': 'Not approved',
};

class PartnerApplicationSummary extends Equatable {
  const PartnerApplicationSummary({
    required this.partnerType,
    required this.status,
    this.businessName,
    this.reviewMessage,
  });

  factory PartnerApplicationSummary.fromJson(Map<String, dynamic> j) => PartnerApplicationSummary(
    partnerType: J.str(j['partnerType']),
    status: J.str(j['status'], 'draft'),
    businessName: J.strOrNull(j['businessName']),
    reviewMessage: J.strOrNull(j['reviewMessage']),
  );

  final String partnerType;
  final String status;
  final String? businessName;
  final String? reviewMessage;

  String get typeLabel => kPartnerTypeLabels[partnerType] ?? 'Partner';
  String get statusLabel => kApplicationStatusLabels[status] ?? status;

  /// The website's next-step label for each status.
  String get actionLabel => switch (status) {
    'draft' => 'Continue application',
    'more_info_requested' => 'Reply to the team',
    'rejected' => 'Edit and resubmit',
    'approved' => 'Manage documents',
    _ => 'View application',
  };

  String get websitePath => '/dashboard/partner/apply/$partnerType';

  @override
  List<Object?> get props => [partnerType, status, businessName, reviewMessage];
}

class DocumentReminder extends Equatable {
  const DocumentReminder({
    required this.partnerType,
    required this.daysLeft,
    required this.expired,
    this.name,
    this.type,
  });

  factory DocumentReminder.fromJson(Map<String, dynamic> j) => DocumentReminder(
    partnerType: J.str(j['partnerType']),
    name: J.strOrNull(j['name']),
    type: J.strOrNull(j['type']),
    daysLeft: J.integer(j['daysLeft']),
    expired: J.boolean(j['expired']),
  );

  final String partnerType;
  final String? name;
  final String? type;
  final int daysLeft;
  final bool expired;

  String get label => name ?? (type ?? 'Document').replaceAll('_', ' ');

  String get when => expired
      ? 'Expired'
      : daysLeft <= 0
      ? 'Expires today'
      : daysLeft == 1
      ? 'Expires tomorrow'
      : 'Expires in $daysLeft days';

  @override
  List<Object?> get props => [partnerType, name, type, daysLeft, expired];
}

/// `GET /v1/partner/dashboard`.
class PartnerDashboard extends Equatable {
  const PartnerDashboard({
    this.applications = const [],
    this.listings = 0,
    this.views = 0,
    this.enquiries = 0,
    this.enquiriesLast30Days = 0,
    this.bookings = 0,
    this.upcomingBookings = 0,
    this.reminders = const [],
  });

  factory PartnerDashboard.fromJson(Map<String, dynamic> j) {
    final listings = J.map(j['listings']);
    final enquiries = J.map(j['enquiries']);
    final bookings = J.map(j['bookings']);
    return PartnerDashboard(
      applications: J.maps(j['applications']).map(PartnerApplicationSummary.fromJson).toList(),
      listings: J.integer(listings['total']),
      views: J.integer(listings['views']),
      enquiries: J.integer(enquiries['total']),
      enquiriesLast30Days: J.integer(enquiries['last30Days']),
      bookings: J.integer(bookings['total']),
      upcomingBookings: J.integer(bookings['upcoming']),
      reminders: J.maps(j['documentReminders']).map(DocumentReminder.fromJson).toList(),
    );
  }

  final List<PartnerApplicationSummary> applications;
  final int listings;
  final int views;
  final int enquiries;
  final int enquiriesLast30Days;
  final int bookings;
  final int upcomingBookings;
  final List<DocumentReminder> reminders;

  bool get isPartner => applications.isNotEmpty;

  @override
  List<Object?> get props => [applications, listings, views, enquiries, bookings, reminders];
}
