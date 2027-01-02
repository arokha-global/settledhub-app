import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../explore/presentation/pages/explore_page.dart';
import '../../data/models/accommodation_model.dart';
import '../cubit/accommodation_list_cubit.dart';
import '../widgets/accommodation_card.dart';

/// Browse accommodation (website: /accommodation). Public — no account needed.
class AccommodationListPage extends StatelessWidget {
  const AccommodationListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => AccommodationListCubit()..load(), child: const _AccommodationListView());
  }
}

class _AccommodationListView extends StatefulWidget {
  const _AccommodationListView();

  @override
  State<_AccommodationListView> createState() => _AccommodationListViewState();
}

class _AccommodationListViewState extends State<_AccommodationListView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        context.read<AccommodationListCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) context.read<AccommodationListCubit>().search(text);
    });
  }

  Future<void> _openFilters(AccommodationFilters current) async {
    final result = await showModalBottomSheet<AccommodationFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: current),
    );
    if (result != null && mounted) context.read<AccommodationListCubit>().applyFilters(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find accommodation'), actions: const [ExploreButton()]),
      body: BlocBuilder<AccommodationListCubit, AccommodationListState>(
        builder: (context, state) {
          final cubit = context.read<AccommodationListCubit>();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: _onSearchChanged,
                        textInputAction: TextInputAction.search,
                        onSubmitted: cubit.search,
                        decoration: const InputDecoration(
                          hintText: 'City, postcode or university',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Badge(
                      isLabelVisible: state.filters.activeCount > 0,
                      label: Text('${state.filters.activeCount}'),
                      child: IconButton.outlined(
                        tooltip: 'Filters',
                        onPressed: () => _openFilters(state.filters),
                        icon: const Icon(Icons.tune),
                      ),
                    ),
                  ],
                ),
              ),
              if (!state.loading && !state.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _countLabel(state),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              Expanded(child: _body(context, state, cubit)),
            ],
          );
        },
      ),
    );
  }

  String _countLabel(AccommodationListState state) {
    final n = state.total + state.visiblePartners.length;
    return '$n${state.showsTail ? '+' : ''} ${n == 1 ? 'place' : 'places'} available';
  }

  /// Filters can leave a page too short to scroll, so ask for the next one directly.
  void _fillScreen(AccommodationListCubit cubit, AccommodationListState state) {
    if (!state.showsTail || state.loading || state.loadingMore || state.loadingPartners) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients && _scroll.position.extentAfter < 600) cubit.loadMore();
    });
  }

  Widget _body(BuildContext context, AccommodationListState state, AccommodationListCubit cubit) {
    if ((state.loading || state.loadingPartners) && state.isEmpty) return const AppListSkeleton();
    if (state.error != null && state.isEmpty) {
      return AppErrorView(message: state.error!, onRetry: cubit.load);
    }
    if (state.isEmpty && !state.showsTail) {
      return AppEmptyView(
        icon: Icons.search_off,
        title: 'No places match',
        message: 'Try a different city or clear the filters.',
        action: state.filters.isEmpty
            ? null
            : OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(160, 44)),
                onPressed: () {
                  _search.clear();
                  cubit.applyFilters(const AccommodationFilters());
                },
                child: const Text('Clear filters'),
              ),
      );
    }
    final own = state.items.length;
    final partners = state.visiblePartners;
    final count = own + partners.length;
    final hasTail = state.showsTail || state.partnersFailed;
    _fillScreen(cubit, state);
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: count + (hasTail ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          if (i >= count) {
            if (!state.showsTail) return _PartnersFailed(onRetry: cubit.retryPartners);
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (i >= own) {
            final home = partners[i - own];
            return PartnerHomeCard(
              home: home,
              onTap: () => context.push(RouteNames.partnerHomePath(home.id, home.browseLocation, home.browsePage), extra: home),
            );
          }
          final item = state.items[i];
          return AccommodationCard(
            item: item,
            onTap: () => context.push(RouteNames.accommodationDetailPath(item.id), extra: item),
          );
        },
      ),
    );
  }
}

class _PartnersFailed extends StatelessWidget {
  const _PartnersFailed({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('Some partner homes could not be loaded.', style: Theme.of(context).textTheme.bodyMedium),
      TextButton(onPressed: onRetry, child: const Text('Try again')),
    ],
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});
  final AccommodationFilters initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  static const double _maxRent = 600;
  late final TextEditingController _city = TextEditingController(text: widget.initial.city ?? '');
  late RangeValues _rent = RangeValues(
    (widget.initial.minRent ?? 0).toDouble().clamp(0.0, _maxRent),
    (widget.initial.maxRent ?? _maxRent).toDouble().clamp(0.0, _maxRent),
  );
  late int? _bedrooms = widget.initial.bedrooms;

  @override
  void dispose() {
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rentLabel = '£${_rent.start.round()} – £${_rent.end.round()}${_rent.end >= _maxRent ? '+' : ''} per week';
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filters', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _city,
            decoration: const InputDecoration(labelText: 'City', prefixIcon: Icon(Icons.location_city)),
          ),
          const SizedBox(height: 20),
          Text('Rent', style: theme.textTheme.titleMedium),
          Text(rentLabel, style: theme.textTheme.bodySmall),
          RangeSlider(values: _rent, min: 0, max: _maxRent, divisions: 24, onChanged: (v) => setState(() => _rent = v)),
          const SizedBox(height: 8),
          Text('Bedrooms', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final n in [null, 1, 2, 3, 4, 5])
                ChoiceChip(
                  label: Text(n == null ? 'Any' : '$n'),
                  selected: _bedrooms == n,
                  selectedColor: context.colors.primary,
                  labelStyle: TextStyle(
                    color: _bedrooms == n ? Colors.white : context.colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _bedrooms = n),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, AccommodationFilters(search: widget.initial.search)),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    AccommodationFilters(
                      search: widget.initial.search,
                      city: _city.text.trim().isEmpty ? null : _city.text.trim(),
                      minRent: _rent.start <= 0 ? null : _rent.start.round(),
                      maxRent: _rent.end >= _maxRent ? null : _rent.end.round(),
                      bedrooms: _bedrooms,
                    ),
                  ),
                  child: const Text('Show results'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
