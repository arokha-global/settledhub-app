import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/json.dart';

class PagedListState<T, F> extends Equatable {
  const PagedListState({
    required this.filters,
    this.items = const [],
    this.total = 0,
    this.page = 0,
    this.hasMore = true,
    this.loading = false,
    this.loadingMore = false,
    this.error,
  });

  final List<T> items;
  final F filters;
  final int total;
  final int page;
  final bool hasMore;
  final bool loading;
  final bool loadingMore;
  final String? error;

  PagedListState<T, F> copyWith({
    List<T>? items,
    F? filters,
    int? total,
    int? page,
    bool? hasMore,
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
  }) => PagedListState(
    items: items ?? this.items,
    filters: filters ?? this.filters,
    total: total ?? this.total,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [items, filters, total, page, hasMore, loading, loadingMore, error];
}

/// Page-paginated list (`?page=&limit=` with `meta.total`). Responses from a
/// superseded [load] are dropped, so fast filter changes never show stale rows.
abstract class PagedListCubit<T, F> extends Cubit<PagedListState<T, F>> {
  PagedListCubit(F initialFilters) : super(PagedListState(filters: initialFilters));

  int _generation = 0;

  Future<Paged<T>> fetch(F filters, int page);

  String idOf(T item);

  Future<void> load({F? filters}) async {
    final gen = ++_generation;
    final f = filters ?? state.filters;
    emit(state.copyWith(filters: f, loading: true, clearError: true));
    try {
      final page = await fetch(f, 1);
      if (gen != _generation || isClosed) return;
      emit(state.copyWith(items: page.items, total: page.total, page: 1, hasMore: page.hasMore, loading: false));
    } catch (e) {
      if (gen != _generation || isClosed) return;
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final gen = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      final next = state.page + 1;
      final page = await fetch(state.filters, next);
      if (gen != _generation || isClosed) return;
      final seen = state.items.map(idOf).toSet();
      emit(
        state.copyWith(
          items: [...state.items, ...page.items.where((e) => !seen.contains(idOf(e)))],
          total: page.total,
          page: next,
          hasMore: page.hasMore && page.items.isNotEmpty,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (gen != _generation || isClosed) return;
      emit(state.copyWith(loadingMore: false));
    }
  }

  void applyFilters(F filters) => load(filters: filters);
}
