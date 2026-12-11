import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_names.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../data/disputes_models.dart';
import '../data/disputes_repository.dart';

/// "Report a problem" link (website: ReportProblemDialog). Signed-out visitors sign in and come back.
class ReportProblemButton extends StatelessWidget {
  const ReportProblemButton({
    super.key,
    required this.subject,
    required this.returnPath,
    this.label = 'Report a problem',
    this.repository,
  });

  final DisputeSubject subject;
  final String returnPath;
  final String label;
  final DisputesRepository? repository;

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthBloc>().state is AuthAuthenticated;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: context.colors.textTertiary),
        icon: const Icon(Icons.error_outline, size: 16),
        label: Text(label),
        onPressed: () {
          if (!signedIn) {
            context.push(RouteNames.signInFrom(returnPath));
            return;
          }
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => ReportProblemSheet(
              subject: subject,
              repository: repository ?? DisputesRepository(),
              router: GoRouter.of(context),
            ),
          );
        },
      ),
    );
  }
}

class ReportProblemSheet extends StatefulWidget {
  const ReportProblemSheet({super.key, required this.subject, required this.repository, this.router});

  final DisputeSubject subject;
  final DisputesRepository repository;
  final GoRouter? router;

  @override
  State<ReportProblemSheet> createState() => _ReportProblemSheetState();
}

class _ReportProblemSheetState extends State<ReportProblemSheet> {
  final _description = TextEditingController();
  DisputeReason? _reason;
  final List<DisputeEvidence> _evidence = [];
  bool _uploading = false;
  bool _submitting = false;
  String? _error;
  String? _createdId;

  @override
  void initState() {
    super.initState();
    _description.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _reason != null && _description.text.trim().length >= kMinDisputeDescription && !_uploading && !_submitting;

  Future<void> _attach() async {
    final room = kMaxDisputeEvidence - _evidence.length;
    if (room <= 0) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: kEvidenceExtensions,
      allowMultiple: true,
      withData: kIsWeb,
    );
    if (result == null || !mounted) return;
    final files = result.files.take(room).toList();
    final tooBig = files.where((f) => f.size > kMaxEvidenceBytes).map((f) => f.name).toList();
    if (tooBig.isNotEmpty) {
      setState(() => _error = '${tooBig.join(', ')} is over 5 MB.');
      return;
    }
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      for (final f in files) {
        final url = await widget.repository.uploadEvidence(name: f.name, path: kIsWeb ? null : f.path, bytes: f.bytes);
        if (!mounted) return;
        setState(() => _evidence.add(DisputeEvidence(url: url, name: f.name)));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'Upload failed');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final created = await widget.repository.create(
        subject: widget.subject,
        reason: _reason!,
        description: _description.text,
        evidence: _evidence,
      );
      if (mounted) setState(() => _createdId = created.id);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e is ApiException ? e.message : 'Could not send your report.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.colors;
    final padding = EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom);
    if (_createdId != null) {
      return Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.check_circle_outline, size: 40, color: c.success),
            const SizedBox(height: 12),
            Text('Thanks, we’ve got it', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              'Our support team will review what happened and update you by email and in your dashboard.',
              style: theme.textTheme.bodyMedium?.copyWith(color: c.textTertiary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final id = _createdId!;
                Navigator.of(context).pop();
                widget.router?.push(RouteNames.disputePath(id));
              },
              child: const Text('Track this case'),
            ),
          ],
        ),
      );
    }
    final hint = disputeDescriptionHint(_description.text);
    return Padding(
      padding: padding,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Report a problem', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Tell us what went wrong. Only you and our support team can see this.',
              style: theme.textTheme.bodyMedium?.copyWith(color: c.textTertiary),
            ),
            if (widget.subject.subjectLabel != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(12)),
                child: Text(widget.subject.subjectLabel!, style: theme.textTheme.titleSmall),
              ),
            ],
            const SizedBox(height: 16),
            DropdownButtonFormField<DisputeReason>(
              initialValue: _reason,
              decoration: const InputDecoration(labelText: 'What kind of problem?', hintText: 'Choose one'),
              items: [for (final r in DisputeReason.values) DropdownMenuItem(value: r, child: Text(r.label))],
              onChanged: (r) => setState(() => _reason = r),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _description,
              minLines: 4,
              maxLines: 8,
              maxLength: kMaxDisputeDescription,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'What happened?',
                alignLabelWithHint: true,
                hintText: 'Include dates, amounts and anything you have already tried.',
                helperText: hint ?? '${_description.text.trim().length} / $kMaxDisputeDescription',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            Text('Evidence (optional)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(
              'Screenshots, receipts or messages. Up to $kMaxDisputeEvidence files, 5 MB each.',
              style: theme.textTheme.bodySmall?.copyWith(color: c.textTertiary),
            ),
            for (final e in _evidence)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.attach_file, size: 18),
                title: Text(e.name ?? 'Attached file', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  tooltip: 'Remove ${e.name ?? 'file'}',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => _evidence.remove(e)),
                ),
              ),
            if (_evidence.length < kMaxDisputeEvidence)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _uploading ? null : _attach,
                  icon: _uploading
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.upload_file, size: 18),
                  label: const Text('Attach files'),
                ),
              ),
            if (_error != null) ...[const SizedBox(height: 10), Text(_error!, style: TextStyle(color: c.error))],
            const SizedBox(height: 16),
            FilledButton(onPressed: _canSubmit ? _submit : null, child: Text(_submitting ? 'Sending…' : 'Send report')),
          ],
        ),
      ),
    );
  }
}
