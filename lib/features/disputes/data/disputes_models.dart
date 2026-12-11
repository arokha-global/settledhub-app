import 'package:equatable/equatable.dart';

import '../../../core/network/json.dart';

enum DisputeType {
  listing('listing', 'Listing'),
  booking('booking', 'Booking'),
  user('user', 'User');

  const DisputeType(this.key, this.label);
  final String key;
  final String label;

  static DisputeType fromKey(String? k) => values.where((v) => v.key == k).firstOrNull ?? listing;
}

enum DisputeReason {
  notAsDescribed('not_as_described', 'Not as described'),
  noShow('no_show', 'No-show'),
  cancellation('cancellation', 'Cancellation'),
  payment('payment', 'Payment problem'),
  safety('safety', 'Safety concern'),
  harassment('harassment', 'Harassment'),
  fraud('fraud', 'Suspected fraud or scam'),
  other('other', 'Something else');

  const DisputeReason(this.key, this.label);
  final String key;
  final String label;

  static DisputeReason fromKey(String? k) => values.where((v) => v.key == k).firstOrNull ?? other;
}

enum DisputeStatus {
  open('open', 'Open'),
  underReview('under_review', 'Under review'),
  resolved('resolved', 'Resolved'),
  rejected('rejected', 'Rejected');

  const DisputeStatus(this.key, this.label);
  final String key;
  final String label;

  bool get isClosed => this == resolved || this == rejected;

  static DisputeStatus fromKey(String? k) => values.where((v) => v.key == k).firstOrNull ?? open;
}

const int kMinDisputeDescription = 20;
const int kMaxDisputeDescription = 4000;
const int kMaxDisputeEvidence = 5;
const int kMaxDisputeComment = 2000;
const int kMaxEvidenceBytes = 5 * 1024 * 1024;
const List<String> kEvidenceExtensions = ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'gif', 'webp'];

/// What a report is about (website: ReportProblemDialog `subject`).
class DisputeSubject extends Equatable {
  const DisputeSubject({required this.type, required this.subjectId, this.subjectModule, this.subjectLabel});

  final DisputeType type;
  final String subjectId;
  final String? subjectModule;
  final String? subjectLabel;

  @override
  List<Object?> get props => [type, subjectId, subjectModule, subjectLabel];
}

class DisputeEvidence extends Equatable {
  const DisputeEvidence({required this.url, this.name});

  factory DisputeEvidence.fromJson(Map<String, dynamic> j) =>
      DisputeEvidence(url: J.str(j['url']), name: J.strOrNull(j['name']));

  final String url;
  final String? name;

  Map<String, dynamic> toJson() => {'url': url, 'name': ?name};

  @override
  List<Object?> get props => [url, name];
}

class DisputeEvent extends Equatable {
  const DisputeEvent({
    required this.id,
    required this.kind,
    required this.byStaff,
    required this.at,
    this.byName,
    this.toStatus,
    this.message,
  });

  factory DisputeEvent.fromJson(Map<String, dynamic> j) => DisputeEvent(
    id: J.id(j['_id'] ?? j['id']),
    kind: J.str(j['kind'], 'comment'),
    byStaff: J.str(j['byRole']) == 'staff',
    byName: J.strOrNull(j['byName']),
    toStatus: J.strOrNull(j['toStatus']) == null ? null : DisputeStatus.fromKey(J.strOrNull(j['toStatus'])),
    message: J.strOrNull(j['message']),
    at: J.date(j['at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
  );

  final String id;

  /// created, status, comment or assigned.
  final String kind;
  final bool byStaff;
  final String? byName;
  final DisputeStatus? toStatus;
  final String? message;
  final DateTime at;

  /// The website's timeline titles.
  String get title => switch (kind) {
    'created' => 'You reported this problem',
    'status' => toStatus == null ? 'Status changed' : 'Status changed to ${toStatus!.label}',
    'comment' => byStaff ? 'SettledHub support replied' : 'You replied',
    _ => 'Case updated',
  };

  @override
  List<Object?> get props => [id, kind, at];
}

class Dispute extends Equatable {
  const Dispute({
    required this.id,
    required this.type,
    required this.subjectId,
    required this.reason,
    required this.status,
    this.subjectModule,
    this.subjectLabel,
    this.description = '',
    this.evidence = const [],
    this.resolutionNote,
    this.createdAt,
    this.updatedAt,
    this.timeline = const [],
  });

  factory Dispute.fromJson(Map<String, dynamic> j) => Dispute(
    id: J.id(j['_id'] ?? j['id']),
    type: DisputeType.fromKey(J.strOrNull(j['type'])),
    subjectId: J.str(j['subjectId']),
    subjectModule: J.strOrNull(j['subjectModule']),
    subjectLabel: J.strOrNull(j['subjectLabel']),
    reason: DisputeReason.fromKey(J.strOrNull(j['reason'])),
    status: DisputeStatus.fromKey(J.strOrNull(j['status'])),
    description: J.str(j['description']),
    evidence: J.maps(j['evidence']).map(DisputeEvidence.fromJson).where((e) => e.url.isNotEmpty).toList(),
    resolutionNote: J.strOrNull(j['resolutionNote']),
    createdAt: J.date(j['createdAt']),
    updatedAt: J.date(j['updatedAt']),
    timeline: J.maps(j['timeline']).map(DisputeEvent.fromJson).toList(),
  );

  final String id;
  final DisputeType type;
  final String subjectId;
  final String? subjectModule;
  final String? subjectLabel;
  final DisputeReason reason;
  final DisputeStatus status;
  final String description;
  final List<DisputeEvidence> evidence;
  final String? resolutionNote;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<DisputeEvent> timeline;

  String get title => subjectLabel ?? '${type.label}: ${reason.label}';

  @override
  List<Object?> get props => [id, status, updatedAt, timeline];
}

/// The website's submit rules for the report form; null when it can be sent.
String? disputeDescriptionHint(String description) {
  final n = description.trim().length;
  return n < kMinDisputeDescription ? 'At least $kMinDisputeDescription characters.' : null;
}
