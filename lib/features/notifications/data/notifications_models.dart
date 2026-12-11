import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/network/json.dart';
import '../../dashboard/data/models/dashboard_models.dart';

/// The website's notification kinds (lib/dashboard/notifications.ts), matched by type prefix.
enum NotificationKind {
  partnerApplication('Partner application', Icons.handshake_outlined),
  partnerDocument('Document reminder', Icons.pending_actions_outlined),
  listing('Listing', Icons.list_alt),
  booking('Booking', Icons.event_available_outlined),
  message('Message', Icons.chat_bubble_outline),
  referral('Referral', Icons.person_add_alt_outlined),
  dispute('Reported problem', Icons.report_outlined),
  event('Event', Icons.calendar_today_outlined),
  saved('Saved item', Icons.bookmark_border),
  security('Account security', Icons.verified_user_outlined),
  general('Update', Icons.notifications_none);

  const NotificationKind(this.label, this.icon);
  final String label;
  final IconData icon;

  static const _prefixes = <(String, NotificationKind)>[
    ('partner_application', partnerApplication),
    ('partner_document', partnerDocument),
    ('listing', listing),
    ('booking', booking),
    ('enquiry', message),
    ('message', message),
    ('conversation', message),
    ('referral', referral),
    ('dispute', dispute),
    ('event', event),
    ('saved', saved),
    ('email', security),
    ('password', security),
    ('security', security),
  ];

  static NotificationKind of(String type) {
    final t = type.toLowerCase();
    for (final (prefix, kind) in _prefixes) {
      if (t.startsWith(prefix)) return kind;
    }
    return general;
  }
}

/// Backend NOTIFICATION_CATEGORIES with the website's preference copy.
enum NotificationCategory {
  listings('listings', 'Listings', 'Approvals, rejections and expiry of the listings you post.'),
  bookings('bookings', 'Bookings', 'Airport pickup confirmations, changes and cancellations.'),
  messages('messages', 'Messages', 'New messages, enquiries and referral requests.'),
  disputes('disputes', 'Reported problems', 'Updates and replies on problems you’ve reported.'),
  account('account', 'Account', 'Partner applications, document reminders and other account news.');

  const NotificationCategory(this.key, this.label, this.description);
  final String key;
  final String label;
  final String description;
}

enum NotificationChannel {
  inApp('inApp', 'In-app'),
  email('email', 'Email');

  const NotificationChannel(this.key, this.label);
  final String key;
  final String label;
}

class NotificationPrefs extends Equatable {
  const NotificationPrefs(this.values);

  /// Missing values default to on, as on the server.
  factory NotificationPrefs.fromJson(Map<String, dynamic> json) => NotificationPrefs({
    for (final c in NotificationCategory.values)
      for (final ch in NotificationChannel.values) (c, ch): J.map(json[c.key])[ch.key] != false,
  });

  static final NotificationPrefs allOn = NotificationPrefs({
    for (final c in NotificationCategory.values)
      for (final ch in NotificationChannel.values) (c, ch): true,
  });

  final Map<(NotificationCategory, NotificationChannel), bool> values;

  bool get(NotificationCategory c, NotificationChannel ch) => values[(c, ch)] ?? true;

  NotificationPrefs set(NotificationCategory c, NotificationChannel ch, bool v) =>
      NotificationPrefs({...values, (c, ch): v});

  @override
  List<Object?> get props => [values.entries.map((e) => '${e.key}=${e.value}').join(',')];
}

class NotificationDayGroup {
  const NotificationDayGroup(this.label, this.items);
  final String label;
  final List<AppNotification> items;
}

/// Newest-first items grouped under Today, Yesterday or the date.
List<NotificationDayGroup> groupByDay(List<AppNotification> items, [DateTime? now]) {
  final today = now ?? DateTime.now();
  String key(DateTime d) => DateFormat('yyyy-MM-dd').format(d.toLocal());
  String label(DateTime d) {
    final k = key(d);
    if (k == key(today)) return 'Today';
    if (k == key(today.subtract(const Duration(days: 1)))) return 'Yesterday';
    return DateFormat('d MMM yyyy').format(d.toLocal());
  }

  final groups = <(String, String, List<AppNotification>)>[];
  for (final n in items) {
    final d = n.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final k = key(d);
    if (groups.isNotEmpty && groups.last.$1 == k) {
      groups.last.$3.add(n);
    } else {
      groups.add((k, label(d), [n]));
    }
  }
  return [for (final g in groups) NotificationDayGroup(g.$2, g.$3)];
}

String formatNotificationTime(DateTime d) => DateFormat('HH:mm').format(d.toLocal());

bool isExternalLink(String link) => RegExp(r'^https?://', caseSensitive: false).hasMatch(link);

enum NotificationFilter { all, unread }

class NotificationsPage extends Equatable {
  const NotificationsPage(this.items, {required this.totalPages, required this.unreadCount, int? total})
    : total = total ?? items.length;
  final List<AppNotification> items;
  final int totalPages;
  final int unreadCount;

  /// Matching notifications across all pages.
  final int total;

  @override
  List<Object?> get props => [items, totalPages, unreadCount, total];
}
