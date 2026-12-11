import 'package:equatable/equatable.dart';

import '../../../../core/network/json.dart';
import '../../../../core/utils/formatters.dart';

/// Job types the backend stores (jobs.service normalizeJobType).
const Map<String, String> kJobTypes = {
  'FULL_TIME': 'Full-time',
  'PART_TIME': 'Part-time',
  'INTERNSHIP': 'Internship',
  'GRADUATE': 'Graduate',
  'PLACEMENT': 'Placement',
};

/// A job listing (schemas/job-listing.schema.ts). The list endpoint returns a subset
/// (JOB_LIST_SELECT); GET /v1/jobs/:id returns the whole document.
class Job extends Equatable {
  const Job({
    required this.id,
    required this.title,
    this.companyName,
    this.location,
    this.workArea,
    this.industry,
    this.description,
    this.requirements,
    this.jobType,
    this.salaryMin,
    this.salaryMax,
    this.salaryCurrency = 'GBP',
    this.salaryCompetitive = false,
    this.visaSponsorship = false,
    this.applicationDeadline,
    this.customQuestions = const [],
    this.postedBy,
    this.createdAt,
  });

  final String id;
  final String title;
  final String? companyName;
  final String? location;

  /// "Northern Quarter, Manchester, M1 1AA" from workAddress, when given.
  final String? workArea;
  final String? industry;
  final String? description;
  final String? requirements;
  final String? jobType;
  final double? salaryMin;
  final double? salaryMax;
  final String salaryCurrency;
  final bool salaryCompetitive;
  final bool visaSponsorship;
  final DateTime? applicationDeadline;

  /// Extra questions the employer asks on the apply form (up to two on the website).
  final List<String> customQuestions;
  final String? postedBy;
  final DateTime? createdAt;

  String get jobTypeLabel => kJobTypes[jobType] ?? Formatters.label(jobType);

  String get locationLabel => location ?? workArea ?? '';

  bool deadlinePassed([DateTime? now]) {
    final d = applicationDeadline;
    if (d == null) return false;
    final today = now ?? DateTime.now();
    return DateTime(d.year, d.month, d.day).isBefore(DateTime(today.year, today.month, today.day));
  }

  /// "£24k – £28k", "£12.50/hr", "Competitive" or null.
  String? get salaryLabel {
    final lo = salaryMin;
    final hi = salaryMax;
    if (lo == null && hi == null) return salaryCompetitive ? 'Competitive' : null;
    final sym = salaryCurrency.toUpperCase() == 'GBP' ? '£' : '${salaryCurrency.toUpperCase()} ';
    final hourly = (hi ?? lo!) < 100;
    String fmt(double v) {
      if (hourly) return '$sym${v.toStringAsFixed(v % 1 == 0 ? 0 : 2)}';
      if (sym == '£') return Formatters.salaryK(v);
      return '$sym${v.round()}';
    }

    final range = lo != null && hi != null && hi != lo
        ? '${fmt(lo)} – ${fmt(hi)}'
        : fmt((lo ?? hi)!);
    return hourly ? '$range/hr' : range;
  }

  factory Job.fromJson(Map<String, dynamic> json) {
    final salary = J.map(json['salary']);
    final work = J.map(json['workAddress']);
    final area = [work['districtArea'], work['cityTown'], work['postcode']]
        .map(J.strOrNull)
        .whereType<String>()
        .join(', ');
    final poster = J.map(json['userId']);
    return Job(
      id: J.id(json['_id'] ?? json['id']),
      title: J.str(json['title'], 'Untitled job'),
      companyName: J.strOrNull(json['companyName']),
      location: J.strOrNull(json['location']),
      workArea: area.isEmpty ? null : area,
      industry: J.strOrNull(json['industry']),
      description: J.strOrNull(json['description']),
      requirements: J.strOrNull(json['requirements']),
      jobType: J.strOrNull(json['jobType']),
      salaryMin: J.dblOrNull(salary['min']),
      salaryMax: J.dblOrNull(salary['max']),
      salaryCurrency: J.str(salary['currency'], 'GBP'),
      salaryCompetitive: J.boolean(salary['isCompetitive']),
      visaSponsorship: J.boolean(json['visaSponsorship']),
      applicationDeadline: J.dateOnly(json['applicationDeadline']),
      customQuestions: J.strings(json['customQuestions']).where((q) => q.trim().isNotEmpty).toList(),
      postedBy: J.strOrNull(poster['name']),
      createdAt: J.date(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [id, title, companyName, jobType, salaryMin, salaryMax, applicationDeadline];
}

/// Filters for GET /v1/jobs (keywords, location, jobType).
class JobFilters extends Equatable {
  const JobFilters({this.keywords, this.location, this.jobType});

  final String? keywords;
  final String? location;
  final String? jobType;

  bool get isEmpty => (keywords?.isEmpty ?? true) && (location?.isEmpty ?? true) && jobType == null;

  Map<String, dynamic> toQuery() => {'keywords': keywords, 'location': location, 'jobType': jobType};

  JobFilters copyWith({String? keywords, String? location, String? jobType, bool clearJobType = false}) => JobFilters(
        keywords: keywords ?? this.keywords,
        location: location ?? this.location,
        jobType: clearJobType ? null : (jobType ?? this.jobType),
      );

  @override
  List<Object?> get props => [keywords, location, jobType];
}

/// Right-to-work choices on the website's apply form (value sent to the API).
const Map<String, String> kRightToWork = {
  'british_citizen': 'British / Irish citizen',
  'settled_status': 'Settled / pre-settled status',
  'current_visa': 'Current valid visa',
  'visa_required': 'Visa sponsorship required',
};

const Map<String, String> kVisaTypes = {
  'skilled_worker': 'Skilled Worker visa',
  'graduate': 'Graduate visa',
  'student': 'Student visa (part-time)',
  'other': 'Other',
};
