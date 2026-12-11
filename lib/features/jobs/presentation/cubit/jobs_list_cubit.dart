import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/job_model.dart';
import '../../data/repositories/jobs_repository.dart';

class JobsListState extends Equatable {
  const JobsListState({
    this.items = const [],
    this.filters = const JobFilters(),
    this.cursor,
    this.loading = false,
    this.loadingMore = false,
    this.error,
  });

  final List<Job> items;
  final JobFilters filters;

  /// Cursor for the next page; null when everything has been loaded.
  final String? cursor;
  final bool loading;
  final bool loadingMore;
  final String? error;

  bool get hasMore => cursor != null;

  JobsListState copyWith({
    List<Job>? items,
    JobFilters? filters,
    String? Function()? cursor,
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
  }) =>
      JobsListState(
        items: items ?? this.items,
        filters: filters ?? this.filters,
        cursor: cursor != null ? cursor() : this.cursor,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [items, filters, cursor, loading, loadingMore, error];
}

/// Job browse (website: /jobs). The API pages by cursor, newest first.
class JobsListCubit extends Cubit<JobsListState> {
  JobsListCubit([JobsRepository? repository])
      : _repository = repository ?? JobsRepository(),
        super(const JobsListState());

  final JobsRepository _repository;
  int _generation = 0;

  Future<void> load({JobFilters? filters}) async {
    final gen = ++_generation;
    final f = filters ?? state.filters;
    emit(state.copyWith(filters: f, loading: true, clearError: true));
    try {
      final page = await _repository.list(filters: f, cursor: null);
      if (gen != _generation) return;
      emit(state.copyWith(items: page.items, cursor: () => page.nextCursor, loading: false));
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
      final page = await _repository.list(filters: state.filters, cursor: state.cursor);
      if (gen != _generation) return;
      final seen = state.items.map((e) => e.id).toSet();
      emit(state.copyWith(
        items: [...state.items, ...page.items.where((e) => !seen.contains(e.id))],
        cursor: () => page.items.isEmpty ? null : page.nextCursor,
        loadingMore: false,
      ));
    } catch (_) {
      if (gen != _generation) return;
      emit(state.copyWith(loadingMore: false));
    }
  }

  void search(String text) => load(filters: state.filters.copyWith(keywords: text.trim()));

  void setLocation(String text) => load(filters: state.filters.copyWith(location: text.trim()));

  void setJobType(String? type) =>
      load(filters: type == null ? state.filters.copyWith(clearJobType: true) : state.filters.copyWith(jobType: type));
}
