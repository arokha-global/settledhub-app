import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../dashboard/presentation/widgets/listing_status_badge.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../dashboard/data/models/dashboard_models.dart';
import '../../../post_listing/presentation/widgets/post_listing_sheet.dart';
import '../cubit/my_listings_cubit.dart';

/// My listings (website: /dashboard/listings). Signed-in only.
class MyListingsPage extends StatelessWidget {
  const MyListingsPage({super.key, this.cubit});

  final MyListingsCubit? cubit;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => (cubit ?? MyListingsCubit())..load(), child: const _MyListingsView());
}

class _MyListingsView extends StatelessWidget {
  const _MyListingsView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My listings'),
        actions: [
          IconButton(tooltip: 'Post new listing', icon: const Icon(Icons.add), onPressed: () => _post(context)),
        ],
      ),
      body: BlocBuilder<MyListingsCubit, MyListingsState>(
        builder: (context, s) {
          final c = context.read<MyListingsCubit>();
          final rows = s.visible;
          final filters = <Widget>[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final m in <ListingModule?>[null, ...ListingModule.values])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${m?.label ?? 'All'} (${s.countFor(m)})'),
                        selected: s.module == m,
                        onSelected: (_) => c.setModule(m),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: c.search,
                    decoration: const InputDecoration(
                      hintText: 'Search listings',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<ListingStatusGroup?>(
                  value: s.status,
                  hint: const Text('All statuses'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All statuses')),
                    for (final g in ListingStatusGroup.values) DropdownMenuItem(value: g, child: Text(g.label)),
                  ],
                  onChanged: c.setStatus,
                ),
              ],
            ),
            const SizedBox(height: 12),
          ];
          final List<Widget> body;
          if (s.loading && s.all.isEmpty) {
            body = [
              for (var i = 0; i < 5; i++)
                Container(
                  height: 76,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
            ];
          } else if (s.error != null && s.all.isEmpty) {
            body = [
              _Empty(
                icon: Icons.cloud_off_outlined,
                title: 'Could not load your listings',
                message: s.error!,
                action: FilledButton(onPressed: c.load, child: const Text('Try again')),
              ),
            ];
          } else if (rows.isEmpty) {
            body = [
              _Empty(
                icon: Icons.inventory_2_outlined,
                title: 'No listings found',
                message: s.search.trim().isNotEmpty
                    ? 'No listings match your search. Try a different term or clear the search.'
                    : s.status != null
                    ? 'No ${s.status!.label.toLowerCase()} listings.'
                    : "You haven't posted any listings yet. Get started!",
                action: s.all.isEmpty
                    ? FilledButton(onPressed: () => _post(context), child: const Text('Post new listing'))
                    : null,
              ),
            ];
          } else {
            body = [for (final l in rows) _ListingRow(listing: l, busy: s.busy.contains(l.id))];
          }
          return RefreshIndicator(
            onRefresh: c.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [...filters, ...body],
            ),
          );
        },
      ),
    );
  }
}

enum _Action { view, edit, sold, deactivate, delete }

class _ListingRow extends StatelessWidget {
  const _ListingRow({required this.listing, required this.busy});
  final MyListing listing;
  final bool busy;

  void _open(BuildContext context) {
    final path = listing.publicPath;
    if (path != null) {
      context.push(path);
    } else if (listing.websiteViewUri != null) {
      openExternal(context, listing.websiteViewUri!);
    }
  }

  Future<void> _edit(BuildContext context) async {
    final inApp = editPathFor(listing);
    if (inApp != null) {
      final changed = await context.push<bool>(inApp);
      if (changed == true && context.mounted) context.read<MyListingsCubit>().load();
    } else if (listing.websiteEditUri != null) {
      await openExternal(context, listing.websiteEditUri!);
    }
  }

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
    required Future<String?> Function() run,
    required String done,
    bool destructive = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: destructive ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error) : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await run();
    messenger.showSnackBar(SnackBar(content: Text(error ?? done)));
  }

  Future<void> _resubmit(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = await context.read<MyListingsCubit>().resubmit(listing);
    if (text.isNotEmpty) messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  void _onAction(BuildContext context, _Action a) {
    final c = context.read<MyListingsCubit>();
    final t = listing.title;
    switch (a) {
      case _Action.view:
        _open(context);
      case _Action.edit:
        _edit(context);
      case _Action.sold:
        _confirm(
          context,
          title: 'Mark as sold/filled?',
          message:
              'This will mark “$t” as sold/filled. The listing will move to your Sold list and no longer appear '
              'in search. You can still view it from the Sold filter.',
          action: 'Mark as sold',
          run: () => c.markSold(listing),
          done: 'Listing marked as sold.',
        );
      case _Action.deactivate:
        _confirm(
          context,
          title: 'Deactivate listing?',
          message:
              'This will deactivate “$t” and archive it. The listing will no longer be visible to others. '
              'You can still view it under the Archived filter.',
          action: 'Deactivate',
          run: () => c.deactivate(listing),
          done: 'Listing deactivated and archived.',
        );
      case _Action.delete:
        _confirm(
          context,
          title: 'Delete listing?',
          message: 'This will permanently delete “$t”. This action cannot be undone.',
          action: 'Delete',
          run: () => c.delete(listing),
          done: 'Listing deleted.',
          destructive: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final theme = Theme.of(context);
    final group = l.statusGroup;
    final canView = l.publicPath != null || l.websiteViewUri != null;
    final canEdit = editPathFor(l) != null || l.websiteEditUri != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: canView ? () => _open(context) : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: l.thumbnail == null
                      ? ColoredBox(
                          color: context.colors.primaryLight,
                          child: Icon(Icons.image_outlined, color: context.colors.primary),
                        )
                      : CachedNetworkImage(
                          imageUrl: l.thumbnail!,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => ColoredBox(color: context.colors.primaryLight),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.title, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      [
                        l.module?.label ?? Formatters.label(l.listingType),
                        if (l.priceDisplay != null && l.priceDisplay != '—') l.priceDisplay!,
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text('${l.viewCount} views · ${l.saveCount} saves', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    ListingStatusBadge(group: group, label: group?.label ?? Formatters.label(l.status)),
                    if (group == ListingStatusGroup.rejected) _RejectionNote(reason: l.rejectionReason),
                    if (l.canResubmit && !busy)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                            onPressed: () => _resubmit(context),
                            icon: const Icon(Icons.send_outlined, size: 16),
                            label: Text(l.resubmitLabel),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else
                PopupMenuButton<_Action>(
                  tooltip: 'Listing actions',
                  onSelected: (a) => _onAction(context, a),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: _Action.view, enabled: canView, child: const Text('View')),
                    PopupMenuItem(
                      value: _Action.edit,
                      enabled: canEdit,
                      child: Text(l.module == ListingModule.jobs ? 'Edit (admin only)' : 'Edit'),
                    ),
                    PopupMenuItem(value: _Action.sold, enabled: l.canMarkSold, child: const Text('Mark Sold/Filled')),
                    PopupMenuItem(value: _Action.deactivate, enabled: l.canDeactivate, child: const Text('Deactivate')),
                    PopupMenuItem(value: _Action.delete, enabled: l.canDelete, child: const Text('Delete')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The website's "Why it wasn't approved" note on rejected listings.
class _RejectionNote extends StatelessWidget {
  const _RejectionNote({this.reason});
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.errorLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 16, color: c.error),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why it wasn’t approved',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: c.error),
                ),
                const SizedBox(height: 2),
                Text(
                  reason ?? 'No reason was given. Check the listing against our posting rules, then resubmit.',
                  style: TextStyle(fontSize: 13, color: c.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _post(BuildContext context) async {
  if (await showPostListingSheet(context) && context.mounted) context.read<MyListingsCubit>().load();
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 60),
    child: Column(
      children: [
        Icon(icon, size: 52, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(height: 12),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}
