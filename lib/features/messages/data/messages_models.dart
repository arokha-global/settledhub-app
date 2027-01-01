import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

/// Backend MESSAGE_MODULES with the website's labels and listing paths.
enum MessageModule {
  accommodation('accommodation', 'Accommodation', '/accommodation'),
  marketplace('marketplace', 'Marketplace', '/marketplace'),
  carRentals('car_rentals', 'Car rental', '/car-rentals'),
  events('events', 'Event', '/events'),
  jobs('jobs', 'Job', '/jobs'),
  advisory('advisory', 'Advisory', '/advisory');

  const MessageModule(this.key, this.label, this.path);
  final String key;
  final String label;
  final String path;

  static MessageModule? fromKey(String? key) =>
      values.where((m) => m.key == key).firstOrNull;

  String listingPath(String id) => '$path/${Uri.encodeComponent(id)}';
}

const int kMaxMessageLength = 2000;
const int kMaxReportDetails = 1000;
const int kMessagePageSize = 30;
const int kThreadPageSize = 20;
const Duration kMessagesPoll = Duration(seconds: 15);

/// Backend MESSAGE_REPORT_REASONS.
enum MessageReportReason {
  spam('Spam'),
  scam('Scam or fraud'),
  harassment('Harassment or threats'),
  inappropriate('Inappropriate content'),
  other('Something else');

  const MessageReportReason(this.label);
  final String label;
}

String? messageBodyError(String body) {
  if (body.trim().isEmpty) return 'Write a message first.';
  if (body.length > kMaxMessageLength)
    return 'Messages can be up to $kMaxMessageLength characters.';
  return null;
}

/// The website's sendErrorMessage: friendly text for rate limits and gone listings.
String sendErrorMessage(Object error, String fallback) {
  if (error is ApiException) {
    switch (error.statusCode) {
      case 429:
        return 'You’re sending messages quickly. Please wait a few minutes and try again.';
      case 404:
        return 'This conversation or listing is no longer available.';
      case 401:
        return 'Your session has ended. Please sign in again.';
      case 400 || 403:
        return error.message;
    }
  }
  return fallback;
}

class MessageThread extends Equatable {
  const MessageThread({
    required this.id,
    required this.subjectTitle,
    required this.otherName,
    required this.lastMessageAt,
    this.module,
    this.subjectId,
    this.otherAvatar,
    this.lastMessagePreview = '',
    this.lastMessageMine = false,
    this.unreadCount = 0,
    this.blockedByMe = false,
  });

  factory MessageThread.fromJson(Map<String, dynamic> j) {
    final subject = J.map(j['subject']);
    final other = J.map(j['otherParticipant']);
    return MessageThread(
      id: J.id(j['_id'] ?? j['id']),
      module: MessageModule.fromKey(J.strOrNull(subject['module'])),
      subjectId: J.strOrNull(subject['id']),
      subjectTitle: J.str(subject['title'], 'Listing'),
      otherName: J.str(other['name'], 'SettledHub member'),
      otherAvatar: J.strOrNull(other['avatar']),
      lastMessagePreview: J.str(j['lastMessagePreview']),
      lastMessageAt:
          J.date(j['lastMessageAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      lastMessageMine: J.boolean(j['lastMessageMine']),
      unreadCount: J.integer(j['unreadCount']),
      blockedByMe: J.boolean(j['blockedByMe']),
    );
  }

  final String id;
  final MessageModule? module;
  final String? subjectId;
  final String subjectTitle;
  final String otherName;
  final String? otherAvatar;
  final String lastMessagePreview;
  final DateTime lastMessageAt;
  final bool lastMessageMine;
  final int unreadCount;

  /// I blocked the other person, so neither of us can send messages.
  final bool blockedByMe;

  String? get listingPath => module == null || subjectId == null
      ? null
      : module!.listingPath(subjectId!);

  MessageThread read() => _copy(unreadCount: 0);

  MessageThread withBlocked(bool blocked) => _copy(blockedByMe: blocked);

  MessageThread _copy({int? unreadCount, bool? blockedByMe}) => MessageThread(
    id: id,
    module: module,
    subjectId: subjectId,
    subjectTitle: subjectTitle,
    otherName: otherName,
    otherAvatar: otherAvatar,
    lastMessagePreview: lastMessagePreview,
    lastMessageAt: lastMessageAt,
    lastMessageMine: lastMessageMine,
    unreadCount: unreadCount ?? this.unreadCount,
    blockedByMe: blockedByMe ?? this.blockedByMe,
  );

  @override
  List<Object?> get props => [
    id,
    lastMessageAt,
    lastMessagePreview,
    unreadCount,
    lastMessageMine,
    blockedByMe,
  ];
}

enum SendStatus { sent, sending, failed }

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.body,
    required this.createdAt,
    required this.mine,
    this.status = SendStatus.sent,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: J.id(j['_id'] ?? j['id']),
    body: J.str(j['body']),
    createdAt: J.date(j['createdAt']) ?? DateTime.now(),
    mine: J.boolean(j['mine']),
  );

  /// Server id, or a local id while [status] is sending or failed.
  final String id;
  final String body;
  final DateTime createdAt;
  final bool mine;
  final SendStatus status;

  bool get isLocal => status != SendStatus.sent;

  ChatMessage withStatus(SendStatus s) => ChatMessage(
    id: id,
    body: body,
    createdAt: createdAt,
    mine: mine,
    status: s,
  );

  @override
  List<Object?> get props => [id, body, createdAt, mine, status];
}

class MessagesPage<T> {
  const MessagesPage(this.items, {required this.hasMore});
  final List<T> items;
  final bool hasMore;
}

/// UK times, as the website formats them in Europe/London.
String formatMessageTime(DateTime d) => DateFormat('HH:mm').format(d.toLocal());

String formatThreadTime(DateTime d, [DateTime? now]) {
  final v = d.toLocal();
  final n = (now ?? DateTime.now()).toLocal();
  if (_sameDay(v, n)) return DateFormat('HH:mm').format(v);
  return v.year == n.year
      ? DateFormat('d MMM').format(v)
      : DateFormat('d MMM yyyy').format(v);
}

String formatDayDivider(DateTime d, [DateTime? now]) {
  final v = d.toLocal();
  final n = (now ?? DateTime.now()).toLocal();
  if (_sameDay(v, n)) return 'Today';
  if (_sameDay(v, n.subtract(const Duration(days: 1)))) return 'Yesterday';
  return DateFormat('d MMM yyyy').format(v);
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
