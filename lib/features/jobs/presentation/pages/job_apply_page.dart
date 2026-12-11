import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/models/job_model.dart';
import '../../data/repositories/jobs_repository.dart';

/// Apply for a job (website: /jobs/:id/apply). Same fields and rules as the
/// website form; the CV goes up as multipart and is emailed to the employer.
class JobApplyPage extends StatefulWidget {
  const JobApplyPage({super.key, required this.id, this.job, this.repository});

  final String id;
  final Job? job;
  final JobsRepository? repository;

  /// Website rule: +44 or 0 followed by 9–10 digits (spaces ignored).
  static String? ukPhone(String? v) {
    final s = (v ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
    if (s.isEmpty) return 'Enter your phone number';
    if (!RegExp(r'^(\+44|0)\d{9,10}$').hasMatch(s)) return 'Enter a valid UK phone number';
    return null;
  }

  static String? optionalUrl(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return null;
    final uri = Uri.tryParse(s);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https')) || uri.host.isEmpty) {
      return 'Enter a full link starting with https://';
    }
    return null;
  }

  @override
  State<JobApplyPage> createState() => _JobApplyPageState();
}

class _JobApplyPageState extends State<JobApplyPage> {
  late final JobsRepository _repo = widget.repository ?? JobsRepository();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _cover = TextEditingController();
  final _linkedin = TextEditingController();
  final _portfolio = TextEditingController();
  final List<TextEditingController> _answers = [];

  Job? _job;
  bool _loadingJob = false;
  String? _loadError;
  String? _rightToWork;
  String? _visaType;
  DateTime? _startDate;
  CvFile? _cv;
  bool _submitting = false;
  bool _submitted = false;
  String? _error;
  bool _showMissing = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthBloc>().state;
    if (auth is AuthAuthenticated) {
      _name.text = auth.user.name;
      _email.text = auth.user.email;
      _phone.text = auth.user.phone ?? '';
    }
    // The list payload has no customQuestions, so always load the full job.
    _setJob(widget.job);
    _loadJob();
  }

  void _setJob(Job? job) {
    _job = job;
    final count = job?.customQuestions.length ?? 0;
    while (_answers.length < count) {
      _answers.add(TextEditingController());
    }
  }

  Future<void> _loadJob() async {
    setState(() {
      _loadingJob = true;
      _loadError = null;
    });
    try {
      final job = await _repo.byId(widget.id);
      if (mounted) setState(() => _setJob(job));
    } catch (e) {
      if (mounted) setState(() => _loadError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingJob = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _cover, _linkedin, _portfolio, ..._answers]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickCv() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: CvFile.allowedExtensions,
    );
    final f = result?.files.single;
    if (f == null) return;
    final cv = CvFile(name: f.name, path: f.path, bytes: f.bytes, size: f.size);
    setState(() => _cv = cv);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  bool get _extrasValid =>
      _rightToWork != null &&
      (_rightToWork != 'visa_required' || _visaType != null) &&
      _startDate != null &&
      _cv != null &&
      _cv!.problem == null;

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState!.validate();
    setState(() => _showMissing = true);
    if (!valid || !_extrasValid) {
      setState(() => _error = 'Please fix the highlighted fields.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _repo.apply(
        widget.id,
        JobApplication(
          fullName: _name.text,
          email: _email.text,
          phone: _phone.text.replaceAll(RegExp(r'[\s\-()]'), ''),
          rightToWork: _rightToWork!,
          visaType: _visaType,
          earliestStartDate: _startDate!,
          cv: _cv!,
          coverLetter: _cover.text,
          linkedinUrl: _linkedin.text,
          portfolioUrl: _portfolio.text,
          customAnswers: _answers.map((c) => c.text).toList(),
        ),
      );
      if (mounted) setState(() => _submitted = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    if (_submitted) {
      return Scaffold(
        appBar: AppBar(),
        body: AppEmptyView(
          icon: Icons.check_circle_outline,
          title: 'Application sent',
          message: 'Your application${job?.companyName == null ? '' : ' to ${job!.companyName}'} '
              'has been sent. The employer will contact you directly.',
          action: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(200, 46)),
            onPressed: () => context.pop(),
            child: const Text('Back to job'),
          ),
        ),
      );
    }
    if (job == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Apply')),
        body: _loadingJob
            ? const Center(child: CircularProgressIndicator())
            : AppErrorView(message: _loadError ?? 'Job not found', onRetry: _loadJob),
      );
    }
    final theme = Theme.of(context);
    final errorStyle = TextStyle(color: theme.colorScheme.error, fontSize: 12);
    return Scaffold(
      appBar: AppBar(title: const Text('Apply')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(job.title, style: theme.textTheme.titleLarge),
            if (job.companyName != null) Text(job.companyName!, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
              ),
            _section(theme, 'Your details'),
            AppTextField(
              controller: _name,
              label: 'Full name *',
              autofillHints: const [AutofillHints.name],
              validator: (v) => Validators.required(v, 'Full name'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _email,
              label: 'Email *',
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _phone,
              label: 'UK phone *',
              hint: '07… or +44…',
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              validator: JobApplyPage.ukPhone,
            ),
            _section(theme, 'CV *'),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                minimumSize: const Size.fromHeight(56),
                side: BorderSide(
                  color: _showMissing && (_cv == null || _cv!.problem != null)
                      ? theme.colorScheme.error
                      : AppColors.border,
                ),
              ),
              onPressed: _pickCv,
              icon: Icon(_cv == null ? Icons.upload_file : Icons.description_outlined),
              label: Text(_cv == null ? 'Upload your CV' : _cv!.name, overflow: TextOverflow.ellipsis),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                _cv?.problem ??
                    (_showMissing && _cv == null ? 'Please upload your CV' : 'PDF, Word, Markdown or image, up to 5 MB'),
                style: (_cv?.problem != null || (_showMissing && _cv == null)) ? errorStyle : theme.textTheme.bodySmall,
              ),
            ),
            _section(theme, 'Right to work in the UK *'),
            DropdownButtonFormField<String>(
              initialValue: _rightToWork,
              hint: const Text('Select your status'),
              items: [
                for (final e in kRightToWork.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              validator: (v) => v == null ? 'Please select your right to work status' : null,
              onChanged: (v) => setState(() {
                _rightToWork = v;
                if (v != 'visa_required') _visaType = null;
              }),
            ),
            if (_rightToWork == 'visa_required') ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _visaType,
                hint: const Text('Visa type needed'),
                items: [
                  for (final e in kVisaTypes.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                validator: (v) => v == null ? 'Please specify your visa type' : null,
                onChanged: (v) => setState(() => _visaType = v),
              ),
            ],
            _section(theme, 'Earliest start date *'),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                side: BorderSide(
                  color: _showMissing && _startDate == null ? theme.colorScheme.error : AppColors.border,
                ),
              ),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(_startDate == null ? 'Choose a date' : Formatters.date(_startDate)),
            ),
            if (_showMissing && _startDate == null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text('Please provide your earliest start date', style: errorStyle),
              ),
            if (job.customQuestions.isNotEmpty) ...[
              _section(theme, 'Questions from the employer'),
              for (var i = 0; i < job.customQuestions.length; i++) ...[
                AppTextField(controller: _answers[i], label: job.customQuestions[i], maxLines: 3),
                const SizedBox(height: 14),
              ],
            ],
            _section(theme, 'Optional'),
            AppTextField(
              controller: _cover,
              label: 'Cover letter',
              hint: 'Why are you a good fit?',
              maxLines: 6,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _linkedin,
              label: 'LinkedIn',
              hint: 'https://linkedin.com/in/…',
              keyboardType: TextInputType.url,
              validator: JobApplyPage.optionalUrl,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _portfolio,
              label: 'Portfolio or website',
              hint: 'https://…',
              keyboardType: TextInputType.url,
              validator: JobApplyPage.optionalUrl,
            ),
            const SizedBox(height: 24),
            AppButton(label: 'Submit application', loading: _submitting, onPressed: _submit),
            const SizedBox(height: 8),
            Text(
              'Your details and CV are sent to the employer for this job only.',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(text, style: theme.textTheme.titleMedium),
      );
}
