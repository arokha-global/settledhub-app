import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/job_model.dart';

/// A CV picked from the device: a path (Android/iOS) or bytes (when no path is given).
class CvFile {
  const CvFile({required this.name, this.path, this.bytes, required this.size});

  final String name;
  final String? path;
  final List<int>? bytes;
  final int size;

  /// Backend limits (jobs/job-cv.constants.ts).
  static const int maxBytes = 5 * 1024 * 1024;
  static const List<String> allowedExtensions = ['pdf', 'doc', 'docx', 'md', 'jpg', 'jpeg', 'png', 'gif', 'webp'];

  String get extension {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  /// The backend checks the part's MIME type, so it must be set explicitly
  /// (Dio would otherwise send application/octet-stream and be rejected).
  String get mimeType => switch (extension) {
        'pdf' => 'application/pdf',
        'doc' => 'application/msword',
        'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'md' => 'text/markdown',
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'gif' => 'image/gif',
        'webp' => 'image/webp',
        _ => 'application/octet-stream',
      };

  /// A user-facing problem with this file, or null when it is fine.
  String? get problem {
    if (!allowedExtensions.contains(extension)) return 'Use a PDF, Word, Markdown or image file';
    if (size > maxBytes) return 'CV must be 5 MB or smaller';
    if (path == null && bytes == null) return 'Could not read that file. Please pick it again.';
    return null;
  }

  Future<MultipartFile> toMultipart() async {
    final type = DioMediaType.parse(mimeType);
    if (path != null) return MultipartFile.fromFile(path!, filename: name, contentType: type);
    return MultipartFile.fromBytes(bytes!, filename: name, contentType: type);
  }
}

/// Fields of the website's apply form (app/(public)/jobs/[id]/apply).
class JobApplication {
  const JobApplication({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.rightToWork,
    required this.earliestStartDate,
    required this.cv,
    this.visaType,
    this.coverLetter,
    this.linkedinUrl,
    this.portfolioUrl,
    this.customAnswers = const [],
  });

  final String fullName;
  final String email;
  final String phone;
  final String rightToWork;
  final DateTime earliestStartDate;
  final CvFile cv;
  final String? visaType;
  final String? coverLetter;
  final String? linkedinUrl;
  final String? portfolioUrl;

  /// One answer per job.customQuestions entry, same order.
  final List<String> customAnswers;

  /// Text fields of the multipart body, exactly as the website sends them.
  Map<String, String> fields() {
    String? opt(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
    final out = <String, String>{
      'fullName': fullName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'rightToWork': rightToWork,
      'earliestStartDate':
          DateTime.utc(earliestStartDate.year, earliestStartDate.month, earliestStartDate.day).toIso8601String(),
    };
    final cover = opt(coverLetter);
    final linkedin = opt(linkedinUrl);
    final portfolio = opt(portfolioUrl);
    final visa = rightToWork == 'visa_required' ? opt(visaType) : null;
    if (cover != null) out['coverLetterText'] = cover;
    if (linkedin != null) out['linkedinUrl'] = linkedin;
    if (portfolio != null) out['portfolioUrl'] = portfolio;
    if (visa != null) out['visaType'] = visa;
    if (customAnswers.isNotEmpty) {
      out['customAnswers'] = jsonEncode({
        for (var i = 0; i < customAnswers.length; i++) '$i': customAnswers[i].trim(),
      });
    }
    return out;
  }

  Future<FormData> toFormData() async {
    final form = FormData.fromMap(fields());
    form.files.add(MapEntry('cv', await cv.toMultipart()));
    return form;
  }
}

class JobsRepository {
  JobsRepository([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<CursorPage<Job>> list({
    JobFilters filters = const JobFilters(),
    String? cursor,
    int limit = AppConfig.pageSize,
  }) async {
    final body = await _api.get(ApiEndpoints.jobs, query: {...filters.toQuery(), 'cursor': cursor, 'limit': limit});
    return CursorPage.fromJson(body, Job.fromJson);
  }

  Future<Job> byId(String id) async =>
      Job.fromJson(J.map(J.unwrap(await _api.get(ApiEndpoints.jobById(id)))));

  /// Guests can apply too (OptionalJwtAuthGuard); signed-in users are
  /// stopped from applying twice ("You have already applied to this job").
  Future<void> apply(String jobId, JobApplication application) async =>
      _api.post(ApiEndpoints.jobApply(jobId), data: await application.toFormData());
}
