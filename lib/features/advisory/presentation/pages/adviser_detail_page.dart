import 'package:flutter/material.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../messages/data/messages_models.dart';
import '../../../messages/presentation/widgets/message_parts.dart';
import '../../data/models/adviser.dart';
import '../../data/repositories/advisory_repository.dart';
import 'advisers_page.dart';
import '../../../disputes/data/disputes_models.dart';
import '../../../disputes/presentation/report_problem.dart';
import '../../../partner/data/listing_views.dart';

/// Adviser profile (website: /advisory/:id). Booking is not offered: the website's booking dialog sends nothing.
class AdviserDetailPage extends StatefulWidget {
  const AdviserDetailPage({super.key, required this.id, this.preview, this.repository});

  final String id;
  final Adviser? preview;
  final AdvisoryRepository? repository;

  @override
  State<AdviserDetailPage> createState() => _AdviserDetailPageState();
}

class _AdviserDetailPageState extends State<AdviserDetailPage> {
  late final AdvisoryRepository _repo = widget.repository ?? AdvisoryRepository();
  Adviser? _adviser;
  List<Adviser> _related = const [];
  bool _loading = true;
  bool _full = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _adviser = widget.preview;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final a = await _repo.byId(widget.id);
      ListingViews.record('advisers', a.id);
      if (!mounted) return;
      setState(() {
        _adviser = a;
        _full = true;
      });
      final related = await _repo.related(a).catchError((_) => <Adviser>[]);
      if (mounted) setState(() => _related = related);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Uri get _web => Uri.parse('${AppConfig.websiteUrl}/advisory/${Uri.encodeComponent(widget.id)}');

  @override
  Widget build(BuildContext context) {
    final a = _adviser;
    if (a == null || (!_full && _error != null)) {
      return DetailLoadingScaffold(
        loading: _loading,
        error: _error,
        onRetry: _load,
        notFound: 'Adviser profile not found',
      );
    }
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => shareLink(a.displayName, _web.toString()),
          ),
          IconButton(
            tooltip: 'Open on website',
            icon: const Icon(Icons.open_in_browser),
            onPressed: () => openExternal(context, _web),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdviserAvatar(adviser: a, size: 88),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(header: true, child: Text(a.displayName, style: theme.textTheme.headlineSmall)),
                      Text(a.professionalRole),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Chip(label: Text(a.categoryLabel)),
                          if (a.verified)
                            Chip(
                              avatar: Icon(Icons.verified, size: 16, color: context.colors.primary),
                              label: Text('Verified'),
                            ),
                          Chip(label: Text(a.rateLabel)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (a.locationLabel.isNotEmpty) DetailLine(icon: Icons.place_outlined, text: a.locationLabel),
            DetailLine(icon: Icons.business_outlined, text: a.firmLabel),
            if (a.languages.isNotEmpty) DetailLine(icon: Icons.translate, text: a.languages.join(' · ')),
            if (a.sessionModes.isNotEmpty) DetailLine(icon: Icons.public, text: a.sessionModes.join(' · ')),
            if (a.kind == AdviserKind.immigration && a.oiscLevel != null)
              DetailLine(icon: Icons.shield_outlined, text: 'OISC Level: ${a.oiscLevel}'),
            if (a.kind == AdviserKind.career && a.industry != null)
              DetailLine(icon: Icons.work_outline, text: a.industry!),
            const SectionTitle('About this Adviser'),
            Text(
              (a.experience?.trim().isNotEmpty ?? false)
                  ? a.experience!.trim()
                  : 'No additional profile information provided yet.',
            ),
            if (a.specialisms.isNotEmpty) ...[
              const SectionTitle('Specialisms'),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final s in a.specialisms) Chip(label: Text(s))]),
            ],
            const SectionTitle('Contact'),
            if (!_full)
              const LinearProgressIndicator()
            else ...[
              if (a.contactEmail != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.email_outlined),
                  title: Text(a.contactEmail!),
                  onTap: () => openExternal(context, Uri(scheme: 'mailto', path: a.contactEmail)),
                ),
              if (a.contactPhone != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone_outlined),
                  title: Text(a.contactPhone!),
                  onTap: () => openExternal(context, telUri(a.contactPhone!)),
                ),
              if (a.contactEmail != null)
                FilledButton(
                  onPressed: () => openExternal(context, Uri(scheme: 'mailto', path: a.contactEmail)),
                  child: const Text('Contact Adviser'),
                )
              else
                const Text('Contact details not provided.'),
              const SizedBox(height: 10),
              MessageOwnerButton(
                module: MessageModule.advisory,
                listingId: a.id,
                ownerId: a.ownerId,
                listingTitle: a.displayName,
                returnPath: RouteNames.adviserDetailPath(a.id),
                label: 'Message the adviser',
              ),
              ReportProblemButton(
                subject: DisputeSubject(
                  type: DisputeType.listing,
                  subjectId: a.id,
                  subjectModule: 'advisory',
                  subjectLabel: a.displayName,
                ),
                returnPath: RouteNames.adviserDetailPath(a.id),
              ),
            ],
            if (_related.isNotEmpty) ...[
              const SectionTitle('Related Advisers'),
              for (final r in _related) AdviserCard(adviser: r),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
