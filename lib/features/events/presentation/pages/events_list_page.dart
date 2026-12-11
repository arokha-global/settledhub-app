import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../../shared/widgets/paged_browse_view.dart';
import '../../data/models/event_model.dart';
import '../cubit/events_list_cubit.dart';
import '../widgets/event_card.dart';

/// Community events (website: /events). Public.
class EventsListPage extends StatelessWidget {
  const EventsListPage({super.key, this.cubit});

  final EventsListCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PagedListCubit<EventItem, EventFilters>>(
      create: (_) => (cubit ?? EventsListCubit())..load(),
      child: Builder(
        builder: (context) {
          final c = context.read<PagedListCubit<EventItem, EventFilters>>() as EventsListCubit;
          return Scaffold(
            appBar: AppBar(title: const Text('Community Events')),
            body: PagedBrowseView<EventItem, EventFilters>(
              searchHint: 'Search events...',
              onSearch: c.search,
              noun: ('event', 'events'),
              chips: [
                const BrowseChip(null, 'All'),
                for (final e in kEventCategories.entries) BrowseChip(e.key, e.value),
              ],
              selectedChip: (f) => f.category,
              onChip: c.setCategory,
              activeFilterCount: (f) => f.activeCount,
              onOpenFilters: (f) async {
                final result = await showModalBottomSheet<EventFilters>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => _EventFilterSheet(initial: f),
                );
                if (result != null) c.applyFilters(result);
              },
              isFiltered: (f) => !f.isEmpty,
              onClearFilters: () => c.applyFilters(const EventFilters()),
              emptyIcon: Icons.event_busy_outlined,
              emptyTitle: 'No events found',
              emptyMessage: 'Try adjusting your filters or check back later for new events.',
              itemBuilder: (context, e) => EventCard(
                event: e,
                onTap: () => context.push(RouteNames.eventDetailPath(e.id), extra: e),
              ),
              footer: const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: InfoNotice(
                  points: [
                    'Refunds (if any) are determined by the event organiser or ticket provider. '
                        'Please check their terms before making any purchase.',
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EventFilterSheet extends StatefulWidget {
  const _EventFilterSheet({required this.initial});
  final EventFilters initial;

  @override
  State<_EventFilterSheet> createState() => _EventFilterSheetState();
}

class _EventFilterSheetState extends State<_EventFilterSheet> {
  late String? _city = widget.initial.city;
  late bool _free = widget.initial.freeOnly;
  late bool _online = widget.initial.onlineOnly;
  late DateTime? _from = widget.initial.dateFrom;
  late DateTime? _to = widget.initial.dateTo;
  late String _sort = widget.initial.sort;

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      initialDateRange: _from != null && _to != null ? DateTimeRange(start: _from!, end: _to!) : null,
      helpText: 'Event dates',
    );
    if (range != null) {
      setState(() {
        _from = range.start;
        _to = range.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dates = _from == null && _to == null
        ? 'Any upcoming date'
        : '${Formatters.date(_from)} – ${Formatters.date(_to)}';
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filters', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _city,
              decoration: const InputDecoration(labelText: 'City', prefixIcon: Icon(Icons.location_city)),
              items: [
                const DropdownMenuItem(value: null, child: Text('All cities')),
                for (final c in kEventCities) DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _city = v),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.date_range),
              title: const Text('Dates'),
              subtitle: Text(dates),
              trailing: _from == null
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      tooltip: 'Clear dates',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _from = null;
                        _to = null;
                      }),
                    ),
              onTap: _pickDates,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Free Only'),
              value: _free,
              onChanged: (v) => setState(() => _free = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Online Only'),
              value: _online,
              onChanged: (v) => setState(() => _online = v),
            ),
            const SizedBox(height: 8),
            Text('Sort by', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kEventSorts.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _sort == e.key,
                    onSelected: (_) => setState(() => _sort = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      widget.initial.withSheet(
                        city: null,
                        freeOnly: false,
                        onlineOnly: false,
                        dateFrom: null,
                        dateTo: null,
                        sort: 'date_asc',
                      ),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      widget.initial.withSheet(
                        city: _city,
                        freeOnly: _free,
                        onlineOnly: _online,
                        dateFrom: _from,
                        dateTo: _to,
                        sort: _sort,
                      ),
                    ),
                    child: const Text('Show results'),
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
