import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../cubit/paged_list_cubit.dart';
import 'state_views.dart';

class BrowseChip {
  const BrowseChip(this.value, this.label);
  final String? value;
  final String label;
}

/// Browse screen body shared by the Explore modules: search, filter button,
/// category chips, result count, then a paged list with skeleton, empty,
/// error and pull-to-refresh states. Expects a [PagedListCubit] above it.
class PagedBrowseView<T, F> extends StatefulWidget {
  const PagedBrowseView({
    super.key,
    required this.searchHint,
    required this.onSearch,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.noun,
    required this.isFiltered,
    required this.onClearFilters,
    this.chips = const [],
    this.selectedChip,
    this.onChip,
    this.activeFilterCount,
    this.onOpenFilters,
    this.header,
    this.footer,
    this.skeletonHeight = 120,
  });

  final String searchHint;
  final ValueChanged<String> onSearch;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;

  /// Singular / plural noun for the count line, e.g. ('event', 'events').
  final (String, String) noun;
  final bool Function(F filters) isFiltered;
  final VoidCallback onClearFilters;
  final List<BrowseChip> chips;
  final String? Function(F filters)? selectedChip;
  final ValueChanged<String?>? onChip;
  final int Function(F filters)? activeFilterCount;
  final ValueChanged<F>? onOpenFilters;
  final Widget? header;
  final Widget? footer;
  final double skeletonHeight;

  @override
  State<PagedBrowseView<T, F>> createState() => PagedBrowseViewState<T, F>();
}

class PagedBrowseViewState<T, F> extends State<PagedBrowseView<T, F>> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  PagedListCubit<T, F> get _cubit => context.read<PagedListCubit<T, F>>();

  void clearSearch() => _search.clear();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients && _scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        _cubit.loadMore();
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

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PagedListCubit<T, F>, PagedListState<T, F>>(
      builder: (context, state) {
        final active = widget.activeFilterCount?.call(state.filters) ?? 0;
        final selected = widget.selectedChip?.call(state.filters);
        return Column(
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
                          if (mounted) widget.onSearch(v);
                        });
                      },
                      onSubmitted: widget.onSearch,
                      decoration: InputDecoration(hintText: widget.searchHint, prefixIcon: const Icon(Icons.search)),
                    ),
                  ),
                  if (widget.onOpenFilters != null) ...[
                    const SizedBox(width: 8),
                    Badge(
                      isLabelVisible: active > 0,
                      label: Text('$active'),
                      child: IconButton.outlined(
                        tooltip: 'Filters',
                        onPressed: () => widget.onOpenFilters!(state.filters),
                        icon: const Icon(Icons.tune),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (widget.chips.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final c in widget.chips)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c.label),
                          selected: selected == c.value,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: selected == c.value ? Colors.white : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => widget.onChip?.call(c.value),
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
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      '${state.total} ${state.total == 1 ? widget.noun.$1 : widget.noun.$2} found',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              ),
            Expanded(child: _body(context, state)),
          ],
        );
      },
    );
  }

  Widget _body(BuildContext context, PagedListState<T, F> state) {
    if (state.loading && state.items.isEmpty) return AppListSkeleton(height: widget.skeletonHeight);
    if (state.error != null && state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _cubit.load,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: box.maxHeight,
              child: AppErrorView(message: state.error!, onRetry: _cubit.load),
            ),
          ),
        ),
      );
    }
    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _cubit.load,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: box.maxHeight,
              child: AppEmptyView(
                icon: widget.emptyIcon,
                title: widget.emptyTitle,
                message: widget.emptyMessage,
                action: widget.isFiltered(state.filters)
                    ? OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(160, 44)),
                        onPressed: () {
                          _search.clear();
                          widget.onClearFilters();
                        },
                        child: const Text('Clear filters'),
                      )
                    : null,
              ),
            ),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cubit.load,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (widget.header != null) SliverToBoxAdapter(child: widget.header),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            sliver: SliverList.separated(
              itemCount: state.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => widget.itemBuilder(context, state.items[i]),
            ),
          ),
          if (state.hasMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (widget.footer != null)
            SliverToBoxAdapter(child: widget.footer),
        ],
      ),
    );
  }
}
