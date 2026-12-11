import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../data/models/adviser.dart';
import '../cubit/advisers_cubit.dart';

/// Adviser Directory 1:1 (website: /advisory).
class AdvisersPage extends StatelessWidget {
  const AdvisersPage({super.key, this.kind = AdviserKind.legal, this.cubit});

  final AdviserKind kind;
  final AdvisersCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => (cubit ?? AdvisersCubit(kind: kind))..load(),
    child: const _Directory(),
  );
}

class _Directory extends StatefulWidget {
  const _Directory();

  @override
  State<_Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<_Directory> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => context.read<AdvisersCubit>().search(q));
  }

  Future<void> _openFilters(AdviserFilters f) async {
    final next = await showModalBottomSheet<AdviserFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: f),
    );
    if (next != null && mounted) context.read<AdvisersCubit>().applyFilters(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advisory'),
        actions: [
          TextButton(
            onPressed: () => openExternal(context, Uri.parse('${AppConfig.websiteUrl}/dashboard/advisory/new')),
            child: const Text('Register as adviser'),
          ),
        ],
      ),
      body: BlocBuilder<AdvisersCubit, AdvisersState>(
        builder: (context, s) {
          final c = context.read<AdvisersCubit>();
          final f = s.filters;
          final rows = s.visible;
          final header = <Widget>[
            Text('Adviser Directory 1:1', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            const Text(
              'Choose a category, filter advisers, and connect with verified professionals across legal, '
              'financial, immigration, and career support.',
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final k in AdviserKind.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: Text(k.tab), selected: f.kind == k, onSelected: (_) => c.setKind(k)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: _onSearch,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      hintText: 'Search name, role or specialism',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: f.activeCount > 0,
                  label: Text('${f.activeCount}'),
                  child: IconButton.filledTonal(
                    tooltip: 'Filters',
                    icon: const Icon(Icons.tune),
                    onPressed: () => _openFilters(f),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!s.loading && s.error == null)
              Text(
                '${rows.length} ${rows.length == 1 ? 'adviser' : 'advisers'} found',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 8),
          ];
          Widget body;
          if (s.loading && s.all.isEmpty) {
            body = Column(
              children: [
                for (var i = 0; i < 4; i++)
                  Container(
                    height: 120,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
              ],
            );
          } else if (s.error != null) {
            body = _Message(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load advisers',
              message: s.error!,
              action: FilledButton(onPressed: c.load, child: const Text('Try again')),
            );
          } else if (rows.isEmpty) {
            body = _Message(
              icon: Icons.search_off,
              title: f.kind.emptyMessage,
              message: f.activeCount > 0 || f.search.isNotEmpty
                  ? 'Try changing or clearing the filters.'
                  : 'No advisers are listed in this category yet.',
              action: f.activeCount > 0
                  ? OutlinedButton(onPressed: c.clearFilters, child: const Text('Clear filters'))
                  : null,
            );
          } else {
            body = Column(children: [for (final a in rows) AdviserCard(adviser: a)]);
          }
          return RefreshIndicator(
            onRefresh: c.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [...header, body],
            ),
          );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        Icon(icon, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(height: 12),
        Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

class AdviserAvatar extends StatelessWidget {
  const AdviserAvatar({super.key, required this.adviser, this.size = 56});
  final Adviser adviser;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = adviser.profilePhoto;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null
            ? ColoredBox(
                color: context.colors.primaryLight,
                child: Icon(Icons.person_outline, color: context.colors.primary, size: size / 2),
              )
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => ColoredBox(color: context.colors.primaryLight),
              ),
      ),
    );
  }
}

class AdviserCard extends StatelessWidget {
  const AdviserCard({super.key, required this.adviser});
  final Adviser adviser;

  @override
  Widget build(BuildContext context) {
    final a = adviser;
    final theme = Theme.of(context);
    final rate = Text(a.rateLabel, style: theme.textTheme.titleSmall?.copyWith(color: context.colors.primary));
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(RouteNames.adviserDetailPath(a.id), extra: a),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdviserAvatar(adviser: a),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            a.displayName,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (a.verified) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.verified, size: 16, color: context.colors.primary, semanticLabel: 'Verified'),
                        ],
                      ],
                    ),
                    Text(a.professionalRole, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (largeText) rate,
                    if (a.locationLabel.isNotEmpty)
                      Text(
                        a.locationLabel,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final m in a.sessionModes)
                          Chip(label: Text(m), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                      ],
                    ),
                  ],
                ),
              ),
              if (!largeText) ...[const SizedBox(width: 8), rate],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});
  final AdviserFilters initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _language = widget.initial.language;
  late String? _mode = widget.initial.mode;
  late String? _city = widget.initial.city;
  late double _max = (widget.initial.maxRate ?? widget.initial.kind.maxRate).toDouble();

  AdviserKind get _kind => widget.initial.kind;

  Widget _drop(String label, String allLabel, List<String> options, String? value, ValueChanged<String?> onChanged) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<String?>(
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          items: [
            DropdownMenuItem(value: null, child: Text(allLabel)),
            for (final o in options) DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: onChanged,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final unit = _kind == AdviserKind.legal ? '£/hr' : '£/session';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Filter ${_kind.tab}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            _drop('Language', 'All Languages', _kind.languages, _language, (v) => setState(() => _language = v)),
            _drop('Session mode', 'All Modes', kSessionModes, _mode, (v) => setState(() => _mode = v)),
            _drop('City', 'All Cities', kAdviserCities, _city, (v) => setState(() => _city = v)),
            Text('Max $unit: £${_max.round()}${_max >= _kind.maxRate ? '+' : ''}'),
            Slider(
              value: _max,
              min: _kind.minRate.toDouble(),
              max: _kind.maxRate.toDouble(),
              divisions: (_kind.maxRate - _kind.minRate) ~/ 5,
              label: '£${_max.round()}',
              onChanged: (v) => setState(() => _max = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, widget.initial.cleared()),
                    child: const Text('Clear'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      AdviserFilters(
                        kind: _kind,
                        search: widget.initial.search,
                        language: _language,
                        mode: _mode,
                        city: _city,
                        maxRate: _max >= _kind.maxRate ? null : _max.round(),
                      ),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
