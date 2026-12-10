import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/accommodation_model.dart';
import '../../data/repositories/accommodation_repository.dart';

class AccommodationListState extends Equatable {
  const AccommodationListState({
    this.items = const [],
    this.filters = const AccommodationFilters(),
    this.total = 0,
    this.page = 0,
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.error,
  });

  final List<Accommodation> items;
  final AccommodationFilters filters;
  final int total;
  final int page;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final String? error;

  AccommodationListState copyWith({
    List<Accommodation>? items,
    AccommodationFilters? filters,
    int? total,
    int? page,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    String? error,
    bool clearError = false,
  }) =>
      AccommodationListState(
        items: items ?? this.items,
        filters: filters ?? this.filters,
        total: total ?? this.total,
        page: page ?? this.page,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        hasMore: hasMore ?? this.hasMore,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [items, filters, total, page, loading, loadingMore, hasMore, error];
}

/// Paged, filterable accommodation list (website: /accommodation).
class AccommodationListCubit extends Cubit<AccommodationListState> {
  AccommodationListCubit([AccommodationRepository? repository])
      : _repository = repository ?? AccommodationRepository(),
        super(const AccommodationListState());

  final AccommodationRepository _repository;

  /// Ignores responses from a search that has since been replaced.
  int _generation = 0;

  Future<void> load({AccommodationFilters? filters}) async {
    final gen = ++_generation;
    final f = filters ?? state.filters;
    emit(state.copyWith(filters: f, loading: true, clearError: true));
    try {
      final page = await _repository.list(filters: f, page: 1);
      if (gen != _generation) return;
      emit(state.copyWith(
        items: page.items,
        total: page.total,
        page: 1,
        hasMore: page.hasMore,
        loading: false,
      ));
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

  void applyFilters(AccommodationFilters filters) => load(filters: filters);
}
