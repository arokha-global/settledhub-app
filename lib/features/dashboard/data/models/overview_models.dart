import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/network/json.dart';

/// Profile checklist items (backend PROFILE_ITEMS) with the website's copy.
enum ProfileItem {
  emailVerified(
    'email_verified',
    'Verify your email',
    'Confirm your address so partners know your enquiries are genuine.',
    'Email verified',
    Icons.mark_email_read_outlined,
    null,
  ),
  university(
    'university',
    'Add your university',
    'We use it to show housing and events near your campus.',
    'University added',
    Icons.school_outlined,
    '${RouteNames.onboarding}?step=study',
  ),
  city(
    'city',
    'Add your city',
    'Get listings and local stores where you will live.',
    'City added',
    Icons.place_outlined,
    '${RouteNames.onboarding}?step=study',
  ),
  arrivalDate(
    'arrival_date',
    'Add your arrival date',
    'We will count down and remind you what to sort before you land.',
    'Arrival date added',
    Icons.flight_land_outlined,
    '${RouteNames.onboarding}?step=arrival',
  ),
  interests(
    'interests',
    'Choose what you need help with',
    'Your overview will suggest the right services first.',
    'Interests chosen',
    Icons.auto_awesome_outlined,
    '${RouteNames.onboarding}?step=interests',
  ),
  resume(
    'resume',
    'Create your CV',
    'Have a CV ready for part-time work and referrals.',
    'CV created',
    Icons.description_outlined,
    null,
  ),
  avatar(
    'avatar',
    'Add a profile photo',
    'A friendly photo helps sellers and landlords reply faster.',
    'Profile photo added',
    Icons.photo_camera_outlined,
    RouteNames.editProfile,
  );

  const ProfileItem(this.key, this.title, this.hint, this.doneLabel, this.icon, this.route);
  final String key;
  final String title;
  final String hint;
  final String doneLabel;
  final IconData icon;

  /// In-app screen that fixes it, or null where the app has none yet.
  final String? route;

  static ProfileItem? fromKey(String? key) => values.where((i) => i.key == key).firstOrNull;
}

/// `GET /v1/dashboard/overview`: profile completeness and counts.
class DashboardOverview extends Equatable {
  const DashboardOverview({
    required this.percent,
    required this.done,
    required this.missing,
    this.unreadMessages = 0,
    this.unreadNotifications = 0,
  });

  factory DashboardOverview.fromJson(Map<String, dynamic> json) {
    final profile = J.map(json['profile']);
    final counts = J.map(json['counts']);
    final done = <ProfileItem>[];
    final missing = <ProfileItem>[];
    for (final raw in J.maps(profile['items'])) {
      final item = ProfileItem.fromKey(J.strOrNull(raw['key']));
      if (item == null) continue;
      (J.boolean(raw['done']) ? done : missing).add(item);
    }
    return DashboardOverview(
      percent: J.integer(profile['percent']).clamp(0, 100),
      done: done,
      missing: missing,
      unreadMessages: J.integer(counts['unreadMessages']),
      unreadNotifications: J.integer(counts['unreadNotifications']),
    );
  }

  final int percent;
  final List<ProfileItem> done;
  final List<ProfileItem> missing;
  final int unreadMessages;
  final int unreadNotifications;

  String get summary => missing.isEmpty
      ? 'Your profile is complete. Nice work.'
      : missing.length == 1
      ? 'One step left to complete your profile.'
      : '${missing.length} steps left to complete your profile.';

  @override
  List<Object?> get props => [percent, done, missing, unreadMessages, unreadNotifications];
}
