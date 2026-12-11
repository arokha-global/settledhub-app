import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/adviser.dart';
import '../../data/repositories/advisory_repository.dart';

class AdvisersState extends Equatable {
  const AdvisersState({this.all = const [], this.filters = const AdviserFilters(), this.loading = true, this.error});

  final List<Adviser> all;
  final AdviserFilters filters;
  final bool loading;
  final String? error;

  List<Adviser> get visible => all.where(filters.matches).toList();

  AdvisersState copyWith({
    List<Adviser>? all,
    AdviserFilters? filters,
    bool? loading,
    String? error,
    bool clearError = false,
  }) => AdvisersState(
    all: all ?? this.all,
    filters: filters ?? this.filters,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [all, filters, loading, error];
}

class AdvisersCubit extends Cubit<AdvisersState> {
  AdvisersCubit({AdvisoryRepository? repository, AdviserKind kind = AdviserKind.legal})
    : _repo = repository ?? AdvisoryRepository(),
      super(AdvisersState(filters: AdviserFilters(kind: kind)));

  final AdvisoryRepository _repo;
  int _generation = 0;

  Future<void> load() async {
    final gen = ++_generation;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final rows = await _repo.list();
      if (!isClosed && gen == _generation) emit(state.copyWith(all: rows, loading: false));
    } catch (e) {
      if (isClosed || gen != _generation) return;
      emit(state.copyWith(loading: false, error: e is ApiException ? e.message : 'Could not load advisers.'));
    }
  }

  void setKind(AdviserKind k) => emit(state.copyWith(filters: state.filters.withKind(k)));
  void search(String q) => emit(state.copyWith(filters: state.filters.copyWith(search: q)));
  void applyFilters(AdviserFilters f) => emit(state.copyWith(filters: f));
  void clearFilters() => emit(state.copyWith(filters: state.filters.cleared()));
}
