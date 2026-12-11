import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/route_names.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/detail_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/disputes_models.dart';
import '../data/disputes_repository.dart';

String _date(DateTime? d) => d == null ? '' : DateFormat('d MMM yyyy').format(d.toLocal());

class DisputeStatusBadge extends StatelessWidget {
  const DisputeStatusBadge({super.key, required this.status});
  final DisputeStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (status) {
      DisputeStatus.open => (c.warningLight, c.warning),
      DisputeStatus.underReview => (c.primaryLight, c.primary),
      DisputeStatus.resolved => (c.successLight, c.success),
      DisputeStatus.rejected => (c.surfaceMuted, c.textTertiary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// Reported problems (website: /dashboard/disputes).
class DisputesPage extends StatefulWidget {
  const DisputesPage({super.key, this.repository});
  final DisputesRepository? repository;

  @override
  State<DisputesPage> createState() => _DisputesPageState();
}

class _DisputesPageState extends State<DisputesPage> {
  late final DisputesRepository _repo = widget.repository ?? DisputesRepository();
  List<Dispute> _items = const [];
  bool _loading = true;
  bool _hasMore = false;
  bool _loadingMore = false;
  int _page = 1;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (items, more) = await _repo.mine();
      if (!mounted) return;
      setState(() {
        _items = items;
        _hasMore = more;
        _page = 1;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e is ApiException ? e.message : 'We couldn’t load your cases.';
        });
      }
    }
  }

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final (items, more) = await _repo.mine(page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...items];
        _hasMore = more;
        _page++;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Disputes')),
      body: _loading
          ? const AppListSkeleton(count: 4, height: 84)
          : _error != null
          ? AppErrorView(message: _error!, onRetry: _load)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Problems you’ve reported about a listing, booking or another user. We’ll update you here and by email.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: context.colors.textTertiary),
                  ),
                  const SizedBox(height: 16),
                  if (_items.isEmpty)
                    const AppEmptyView(
                      icon: Icons.verified_user_outlined,
                      title: 'No reported problems',
                      message:
                          'If something goes wrong with a listing or booking, use “Report a problem” on that page and you can follow the case here.',
                    ),
                  for (final d in _items)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        title: Text(d.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              DisputeStatusBadge(status: d.status),
                              Text('${d.reason.label} · ${_date(d.createdAt)}', style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await context.push(RouteNames.disputePath(d.id));
                          if (mounted) _load();
                        },
                      ),
                    ),
                  if (_hasMore)
                    OutlinedButton(
                      onPressed: _loadingMore ? null : _more,
                      child: Text(_loadingMore ? 'Loading…' : 'Load more'),
                    ),
                ],
              ),
            ),
    );
  }
}

/// One case (website: /dashboard/disputes/:id): what was reported, outcome, updates and replies.
class DisputeDetailPage extends StatefulWidget {
  const DisputeDetailPage({super.key, required this.id, this.repository});
  final String id;
  final DisputesRepository? repository;

  @override
  State<DisputeDetailPage> createState() => _DisputeDetailPageState();
}

class _DisputeDetailPageState extends State<DisputeDetailPage> {
  late final DisputesRepository _repo = widget.repository ?? DisputesRepository();
  final _reply = TextEditingController();
  Dispute? _d;
  String? _error;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await _repo.get(widget.id);
      if (mounted) setState(() => _d = d);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException && e.statusCode == 404
              ? 'We couldn’t find this case.'
              : 'We couldn’t load this case.',
        );
      }
    }
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty || _sending) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      final d = await _repo.comment(widget.id, text);
      if (!mounted) return;
      _reply.clear();
      setState(() => _d = d);
      messenger.showSnackBar(const SnackBar(content: Text('Message sent.')));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Your message wasn’t sent. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final theme = Theme.of(context);
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: Text(d?.title ?? 'Case details')),
      body: _error != null
          ? AppErrorView(message: _error!, onRetry: _load)
          : d == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CASE SUMMARY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6,
                              color: c.textTertiary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _Fact('Status', child: DisputeStatusBadge(status: d.status)),
                          _Fact('Reason', text: d.reason.label),
                          _Fact('Reported', text: _date(d.createdAt)),
                          const SizedBox(height: 6),
                          Text('We’ll update you here and by email.', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('What you reported', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(d.description, style: theme.textTheme.bodyMedium),
                  for (final e in d.evidence)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.attach_file, size: 18),
                      title: Text(e.name ?? 'Attached file'),
                      onTap: () => openExternal(context, Uri.parse(e.url)),
                    ),
                  if (d.resolutionNote != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Outcome', style: theme.textTheme.titleSmall),
                          const SizedBox(height: 4),
                          Text(d.resolutionNote!),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text('Updates', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final e in d.timeline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            e.byStaff ? Icons.support_agent : Icons.person_outline,
                            size: 20,
                            color: e.byStaff ? c.primary : c.textTertiary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.title, style: theme.textTheme.titleSmall),
                                Text(
                                  DateFormat('d MMM yyyy, HH:mm').format(e.at.toLocal()),
                                  style: theme.textTheme.bodySmall,
                                ),
                                if (e.message != null && e.message!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(e.message!),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (d.status.isClosed)
                    Text(
                      'This case is closed. If you still need help, report a new problem or contact us.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: c.textTertiary),
                    )
                  else ...[
                    TextField(
                      controller: _reply,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: kMaxDisputeComment,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Add more information', alignLabelWithHint: true),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: _sending ? null : _send,
                        child: Text(_sending ? 'Sending…' : 'Send'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, {this.text, this.child});
  final String label;
  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(label, style: TextStyle(color: context.colors.textTertiary)),
        ),
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: child ?? Text(text ?? '')),
        ),
      ],
    ),
  );
}
