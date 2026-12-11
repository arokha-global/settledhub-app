import 'package:flutter/material.dart';

import '../../../app/routes/deep_links.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json.dart';
import '../../../shared/widgets/detail_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/partner_models.dart';

/// Partner hub (website: /dashboard/partner). Applications and documents are managed on the website.
class PartnerHubPage extends StatefulWidget {
  const PartnerHubPage({super.key, this.load});

  final Future<PartnerDashboard> Function()? load;

  @override
  State<PartnerHubPage> createState() => _PartnerHubPageState();
}

class _PartnerHubPageState extends State<PartnerHubPage> {
  PartnerDashboard? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<PartnerDashboard> _remote() async =>
      PartnerDashboard.fromJson(J.map(J.unwrap(await ApiClient.instance.get(ApiEndpoints.partnerDashboard))));

  Future<void> _fetch() async {
    setState(() => _error = null);
    try {
      final d = await (widget.load ?? _remote)();
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'We couldn’t load your partner hub.');
    }
  }

  void _web(String path) => openExternal(context, websiteUriFor(path));

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final theme = Theme.of(context);
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Partner hub')),
      body: _error != null
          ? AppErrorView(message: _error!, onRetry: _fetch)
          : d == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetch,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (!d.isPartner) ...[
                    Text('Reach international students across the UK', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      'Apply to become a SettledHub partner. It’s free, our team reviews every application, and once '
                      'you’re approved you can list, take enquiries and track how your listings perform here.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: c.textTertiary),
                    ),
                    const SizedBox(height: 16),
                    for (final e in kPartnerTypeLabels.entries)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(e.value),
                          trailing: const Icon(Icons.open_in_new, size: 18),
                          onTap: () => _web('/dashboard/partner/apply/${e.key}'),
                        ),
                      ),
                  ] else ...[
                    for (final r in d.reminders)
                      Card(
                        color: r.expired ? c.errorLight : c.warningLight,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(Icons.pending_actions_outlined, color: r.expired ? c.error : c.warning),
                          title: Text(r.label),
                          subtitle: Text('${kPartnerTypeLabels[r.partnerType] ?? 'Partner'} · ${r.when}'),
                          trailing: const Icon(Icons.open_in_new, size: 18),
                          onTap: () => _web('/dashboard/partner/apply/${r.partnerType}'),
                        ),
                      ),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.7,
                      children: [
                        _Tile(icon: Icons.list_alt, label: 'Listings', value: d.listings),
                        _Tile(
                          icon: Icons.visibility_outlined,
                          label: 'Listing views',
                          value: d.views,
                          detail: 'Across all your listings',
                        ),
                        _Tile(
                          icon: Icons.mail_outline,
                          label: 'Enquiries',
                          value: d.enquiries,
                          detail: '${d.enquiriesLast30Days} in the last 30 days',
                        ),
                        if (d.bookings > 0)
                          _Tile(
                            icon: Icons.flight_land_outlined,
                            label: 'Pickup bookings',
                            value: d.bookings,
                            detail: '${d.upcomingBookings} upcoming',
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('Applications', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final a in d.applications)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.businessName ?? a.typeLabel, style: theme.textTheme.titleSmall),
                              const SizedBox(height: 2),
                              Text('${a.typeLabel} · ${a.statusLabel}', style: theme.textTheme.bodySmall),
                              if (a.reviewMessage != null) ...[
                                const SizedBox(height: 6),
                                Text(a.reviewMessage!, style: theme.textTheme.bodyMedium),
                              ],
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _web(a.websitePath),
                                  icon: const Icon(Icons.open_in_new, size: 16),
                                  label: Text(a.actionLabel),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      'Applications, documents, enquiries and bookings open on settledhub.com.',
                      style: theme.textTheme.bodySmall?.copyWith(color: c.textTertiary),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.value, this.detail});
  final IconData icon;
  final String label;
  final int value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: c.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label, style: TextStyle(fontSize: 12, color: c.textTertiary), maxLines: 1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('$value', style: Theme.of(context).textTheme.titleLarge),
            if (detail != null)
              Text(
                detail!,
                style: TextStyle(fontSize: 11, color: c.textTertiary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}
