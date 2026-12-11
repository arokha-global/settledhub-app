import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/detail_widgets.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../saved/data/repositories/saved_repository.dart';
import '../../../saved/presentation/widgets/save_button.dart';
import '../../data/models/job_model.dart';
import '../../data/repositories/jobs_repository.dart';
import '../widgets/job_card.dart';
import '../../../disputes/data/disputes_models.dart';
import '../../../disputes/presentation/report_problem.dart';
import '../../../partner/data/listing_views.dart';

/// Job detail (website: /jobs/:id). Employer contact details are never shown;
/// applications go through the form, which emails the employer.
class JobDetailPage extends StatefulWidget {
  const JobDetailPage({super.key, required this.id, this.preview, this.repository});

  final String id;
  final Job? preview;
  final JobsRepository? repository;

  @override
  State<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends State<JobDetailPage> {
  late final JobsRepository _repo = widget.repository ?? JobsRepository();
  Job? _job;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _job = widget.preview;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final job = await _repo.byId(widget.id);
      ListingViews.record('jobs', job.id);
      if (mounted) setState(() => _job = job);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    if (job == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : AppErrorView(message: _error ?? 'Job not found', onRetry: _load),
      );
    }
    final theme = Theme.of(context);
    final closed = job.deadlinePassed();
    final salary = job.salaryLabel;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Open on website',
            icon: const Icon(Icons.open_in_new),
            onPressed: () => openExternal(context, Uri.parse('${AppConfig.websiteUrl}/jobs/${job.id}')),
          ),
          SaveButton(type: SavedType.job, id: job.id, returnTo: RouteNames.jobDetailPath(job.id)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            Row(
              children: [
                CompanyAvatar(name: job.companyName ?? job.title, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.title, style: theme.textTheme.headlineSmall),
                      if (job.companyName != null) Text(job.companyName!, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (job.jobType != null) JobChip(job.jobTypeLabel),
                if (job.visaSponsorship) const JobChip('Visa sponsorship', tone: ChipTone.success),
                if (closed) const JobChip('Applications closed', tone: ChipTone.warning),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    if (salary != null) _fact(Icons.payments_outlined, 'Salary', salary),
                    if (job.locationLabel.isNotEmpty) _fact(Icons.place_outlined, 'Location', job.locationLabel),
                    if (job.workArea != null && job.workArea != job.location)
                      _fact(Icons.business_outlined, 'Work address', job.workArea!),
                    if (job.industry != null) _fact(Icons.category_outlined, 'Industry', job.industry!),
                    if (job.applicationDeadline != null)
                      _fact(Icons.event_outlined, 'Apply by', Formatters.date(job.applicationDeadline)),
                    if (job.createdAt != null) _fact(Icons.schedule, 'Posted', Formatters.relative(job.createdAt)),
                  ],
                ),
              ),
            ),
            if (_error != null && !_loading)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('Could not refresh: $_error', style: TextStyle(color: theme.colorScheme.error)),
              ),
            if (job.description != null) ...[
              _heading(theme, 'About the role'),
              SelectableText(job.description!, style: theme.textTheme.bodyLarge),
            ],
            if (job.requirements != null) ...[
              _heading(theme, 'Requirements'),
              SelectableText(job.requirements!, style: theme.textTheme.bodyLarge),
            ],
            const SizedBox(height: 12),
            ReportProblemButton(
              subject: DisputeSubject(
                type: DisputeType.listing,
                subjectId: job.id,
                subjectModule: 'jobs',
                subjectLabel: job.companyName == null ? job.title : '${job.title} at ${job.companyName}',
              ),
              returnPath: RouteNames.jobDetailPath(job.id),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: closed ? null : () => context.push(RouteNames.jobApplyPath(job.id), extra: job),
            icon: const Icon(Icons.send_outlined),
            label: Text(closed ? 'Applications closed' : 'Apply now'),
          ),
        ),
      ),
    );
  }

  Widget _fact(IconData icon, String label, String value) => ListTile(
    dense: true,
    leading: Icon(icon, color: context.colors.primary),
    title: Text(label, style: Theme.of(context).textTheme.bodySmall),
    subtitle: Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15)),
  );

  Widget _heading(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(text, style: theme.textTheme.titleLarge),
  );
}
