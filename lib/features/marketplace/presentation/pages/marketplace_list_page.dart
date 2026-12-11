import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../data/models/marketplace_item.dart';
import '../cubit/marketplace_list_cubit.dart';
import '../widgets/marketplace_card.dart';

/// Browse the marketplace (website: /marketplace). Public.
class MarketplaceListPage extends StatelessWidget {
  const MarketplaceListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => MarketplaceListCubit()..load(), child: const _MarketplaceView());
  }
}

class _MarketplaceView extends StatefulWidget {
  const _MarketplaceView();

  @override
  State<_MarketplaceView> createState() => _MarketplaceViewState();
}

class _MarketplaceViewState extends State<_MarketplaceView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        context.read<MarketplaceListCubit>().loadMore();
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

  Future<void> _openFilters(MarketplaceFilters current) async {
    final result = await showModalBottomSheet<MarketplaceFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: current),
    );
    if (result != null && mounted) context.read<MarketplaceListCubit>().applyFilters(result);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MarketplaceListCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Marketplace')),
      body: BlocBuilder<MarketplaceListCubit, MarketplaceListState>(
        builder: (context, state) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onChanged: (v) {
                        _debounce?.cancel();
                        _debounce = Timer(const Duration(milliseconds: 450), () {
                          if (mounted) cubit.search(v);
                        });
                      },
                      onSubmitted: cubit.search,
                      decoration: const InputDecoration(
                        hintText: 'Search furniture, books, bikes…',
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  for (final e in [const MapEntry<String?, String>(null, 'All'), ...kMarketplaceCategories.entries])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: state.filters.category == e.key,
                        selectedColor: context.colors.primary,
                        labelStyle: TextStyle(
                          color: state.filters.category == e.key ? Colors.white : context.colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => cubit.setCategory(e.key),
                      ),
                    ),
                ],
              ),
            ),
            if (!state.loading && state.error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${state.total} ${state.total == 1 ? 'item' : 'items'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            Expanded(child: _body(context, state, cubit)),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, MarketplaceListState state, MarketplaceListCubit cubit) {
    if (state.loading && state.items.isEmpty) return const AppListSkeleton(height: 200);
    if (state.error != null && state.items.isEmpty) {
      return AppErrorView(message: state.error!, onRetry: cubit.load);
    }
    if (state.items.isEmpty) {
      return AppEmptyView(
        icon: Icons.storefront_outlined,
        title: 'Nothing here yet',
        message: 'Try another category or clear the filters.',
        action: state.filters.isEmpty
            ? null
            : OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(160, 44)),
                onPressed: () {
                  _search.clear();
                  cubit.applyFilters(const MarketplaceFilters());
                },
                child: const Text('Clear filters'),
              ),
      );
    }
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            sliver: SliverGrid.builder(
              itemCount: state.items.length,
              gridDelegate: marketplaceGridDelegate(context),
              itemBuilder: (context, i) {
                final item = state.items[i];
                return MarketplaceCard(
                  item: item,
                  onTap: () => context.push(RouteNames.marketplaceDetailPath(item.id), extra: item),
                );
              },
            ),
          ),
          if (state.hasMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});
  final MarketplaceFilters initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  static const double _cap = 500;
  late final Set<String> _conditions = {...widget.initial.conditions};
  late double _maxPrice = (widget.initial.maxPricePounds ?? _cap).toDouble().clamp(0.0, _cap);
  late final TextEditingController _city = TextEditingController(text: widget.initial.city ?? '');
  late String _sort = widget.initial.sort;

  @override
  void dispose() {
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filters', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Text('Condition', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kMarketplaceConditions.entries)
                  FilterChip(
                    label: Text(e.value),
                    selected: _conditions.contains(e.key),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _conditions.add(e.key);
                      } else {
                        _conditions.remove(e.key);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Max price', style: theme.textTheme.titleMedium),
            Text(_maxPrice >= _cap ? 'Any price' : 'Up to £${_maxPrice.round()}', style: theme.textTheme.bodySmall),
            Slider(value: _maxPrice, min: 0, max: _cap, divisions: 50, onChanged: (v) => setState(() => _maxPrice = v)),
            const SizedBox(height: 8),
            TextField(
              controller: _city,
              decoration: const InputDecoration(labelText: 'City', prefixIcon: Icon(Icons.location_city)),
            ),
            const SizedBox(height: 20),
            Text('Sort by', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in kMarketplaceSorts.entries)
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
                      widget.initial.withSheet(conditions: {}, maxPricePounds: null, city: null, sort: 'newest'),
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
                        conditions: _conditions,
                        maxPricePounds: _maxPrice >= _cap ? null : _maxPrice.round(),
                        city: _city.text,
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

/// Two-column grid on phones; cards grow taller with the system text size.
SliverGridDelegate marketplaceGridDelegate(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 220,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.6 / scale.clamp(1.0, 2.2),
  );
}
