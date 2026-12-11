import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/saved_entry.dart';
import '../cubit/saved_cubit.dart';

/// Saved items grouped by type (website: /dashboard/saved). Signed-in only.
class SavedPage extends StatelessWidget {
  const SavedPage({super.key, this.cubit});

  final SavedCubit? cubit;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => (cubit ?? SavedCubit())..load(), child: const _SavedView());
}

class _SavedView extends StatelessWidget {
  const _SavedView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: BlocBuilder<SavedCubit, SavedState>(
        builder: (context, s) {
          final c = context.read<SavedCubit>();
          final List<Widget> children;
          if (s.loading && s.items.isEmpty) {
            children = [
              for (var i = 0; i < 6; i++)
                Container(
                  height: 64,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
            ];
          } else if (s.error != null && s.items.isEmpty) {
            children = [
              _Centered(
                icon: Icons.cloud_off_outlined,
                title: 'Could not load saved items',
                message: s.error!,
                action: FilledButton(onPressed: c.load, child: const Text('Try again')),
              ),
            ];
          } else if (s.items.isEmpty) {
            children = [
              _Centered(
                icon: Icons.bookmark_border,
                title: 'No saved items',
                message: 'Items you save will appear here.',
                action: FilledButton(
                  onPressed: () => context.go(RouteNames.accommodation),
                  child: const Text('Browse listings'),
                ),
              ),
            ];
          } else {
            children = [
              if (s.types.length > 1)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('All (${s.items.length})'),
                          selected: s.filter == null,
                          onSelected: (_) => c.setFilter(null),
                        ),
                      ),
                      for (final t in s.types)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${t.groupLabel} (${s.items.where((e) => e.type == t).length})'),
                            selected: s.filter == t,
                            onSelected: (_) => c.setFilter(t),
                          ),
                        ),
                    ],
                  ),
                ),
              for (final (label, rows) in s.groups) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                  child: Semantics(
                    header: true,
                    child: Text('$label (${rows.length})', style: theme.textTheme.titleMedium),
                  ),
                ),
                for (final e in rows) _SavedRow(entry: e, removing: s.removing.contains(e.id)),
              ],
            ];
          }
          return RefreshIndicator(
            onRefresh: c.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: children,
            ),
          );
        },
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.entry, required this.removing});
  final SavedEntry entry;
  final bool removing;

  Future<void> _remove(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<SavedCubit>().remove(entry);
    messenger.showSnackBar(SnackBar(content: Text(ok ? 'Removed from saved' : 'Could not remove. Try again.')));
  }

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final theme = Theme.of(context);
    final path = e.path;
    final meta = [
      e.type?.label ?? Formatters.label(e.type?.api),
      if (e.savedAt != null) 'Saved ${Formatters.date(e.savedAt!.toLocal())}',
    ].join(' · ');
    return Opacity(
      opacity: e.unavailable ? 0.75 : 1,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          onTap: path == null ? null : () => context.push(path),
          leading: CircleAvatar(
            backgroundColor: context.colors.primaryLight,
            child: Icon(Icons.bookmark, color: context.colors.primary),
          ),
          title: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (e.subtitle != null) Text(e.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(meta, style: theme.textTheme.bodySmall),
              if (e.unavailable)
                Text(e.unavailableText, style: theme.textTheme.bodySmall?.copyWith(color: context.colors.warning)),
            ],
          ),
          trailing: removing
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
              : IconButton(
                  tooltip: 'Remove from saved',
                  icon: const Icon(Icons.bookmark_remove_outlined),
                  onPressed: e.type == null ? null : () => _remove(context),
                ),
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 80),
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
