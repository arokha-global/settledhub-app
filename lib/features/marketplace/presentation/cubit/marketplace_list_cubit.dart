import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/marketplace_item.dart';
import '../../data/repositories/marketplace_repository.dart';

class MarketplaceListState extends Equatable {
  const MarketplaceListState({
    this.items = const [],
    this.filters = const MarketplaceFilters(),
    this.total = 0,
    this.page = 0,
    this.hasMore = true,
    this.loading = false,
    this.loadingMore = false,
    this.error,
  });

  final List<MarketplaceItem> items;
  final MarketplaceFilters filters;
  final int total;
  final int page;
  final bool hasMore;
  final bool loading;
  final bool loadingMore;
  final String? error;

  MarketplaceListState copyWith({
    List<MarketplaceItem>? items,
    MarketplaceFilters? filters,
    int? total,
    int? page,
    bool? hasMore,
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
  }) =>
      MarketplaceListState(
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

class MarketplaceListCubit extends Cubit<MarketplaceListState> {
  MarketplaceListCubit([MarketplaceRepository? repository])
      : _repository = repository ?? MarketplaceRepository(),
        super(const MarketplaceListState());

  final MarketplaceRepository _repository;
  int _generation = 0;

  Future<void> load({MarketplaceFilters? filters}) async {
    final gen = ++_generation;
    final f = filters ?? state.filters;
    emit(state.copyWith(filters: f, loading: true, clearError: true));
    try {
      final page = await _repository.list(filters: f, page: 1);
      if (gen != _generation) return;
      emit(state.copyWith(items: page.items, total: page.total, page: 1, hasMore: page.hasMore, loading: false));
    } catch (e) {
      if (gen != _generation) return;
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final gen = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      final next = state.page + 1;
      final page = await _repository.list(filters: state.filters, page: next);
      if (gen != _generation) return;
      final seen = state.items.map((e) => e.id).toSet();
      emit(state.copyWith(
        items: [...state.items, ...page.items.where((e) => !seen.contains(e.id))],
        total: page.total,
        page: next,
        hasMore: page.hasMore && page.items.isNotEmpty,
        loadingMore: false,
      ));
    } catch (_) {
      if (gen != _generation) return;
      emit(state.copyWith(loadingMore: false));
    }
  }

  void search(String text) => load(filters: state.filters.copyWith(search: text.trim()));

  void setCategory(String? category) => load(
        filters: category == null
            ? state.filters.copyWith(clearCategory: true)
            : state.filters.copyWith(category: category),
      );

  void applyFilters(MarketplaceFilters filters) => load(filters: filters);
}
