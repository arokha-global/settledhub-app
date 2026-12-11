import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/saved_entry.dart';
import '../../data/repositories/saved_repository.dart';

class SavedState extends Equatable {
  const SavedState({this.items = const [], this.filter, this.loading = true, this.error, this.removing = const {}});

  final List<SavedEntry> items;

  /// Null shows every type.
  final SavedType? filter;
  final bool loading;
  final String? error;
  final Set<String> removing;

  /// Rows grouped by type in SavedType order; unknown types last.
  List<(String, List<SavedEntry>)> get groups {
    final out = <(String, List<SavedEntry>)>[];
    for (final t in SavedType.values) {
      if (filter != null && filter != t) continue;
      final rows = items.where((e) => e.type == t).toList();
      if (rows.isNotEmpty) out.add((t.groupLabel, rows));
    }
    final other = items.where((e) => e.type == null).toList();
    if (filter == null && other.isNotEmpty) out.add(('Other', other));
    return out;
  }

  /// Types present, for the filter chips.
  List<SavedType> get types => [
    for (final t in SavedType.values)
      if (items.any((e) => e.type == t)) t,
  ];

  SavedState copyWith({
    List<SavedEntry>? items,
    SavedType? filter,
    bool clearFilter = false,
    bool? loading,
    String? error,
    bool clearError = false,
    Set<String>? removing,
  }) => SavedState(
    items: items ?? this.items,
    filter: clearFilter ? null : (filter ?? this.filter),
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    removing: removing ?? this.removing,
  );

  @override
  List<Object?> get props => [items, filter, loading, error, removing];
}

class SavedCubit extends Cubit<SavedState> {
  SavedCubit({SavedRepository? repository}) : _repo = repository ?? SavedRepository.instance, super(const SavedState());

  final SavedRepository _repo;
  int _generation = 0;

  Future<void> load() async {
    final gen = ++_generation;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final rows = await _repo.all();
      if (isClosed || gen != _generation) return;
      final keep = state.filter != null && rows.any((e) => e.type == state.filter);
      emit(state.copyWith(items: rows, loading: false, clearFilter: !keep));
    } catch (e) {
      if (isClosed || gen != _generation) return;
      emit(state.copyWith(loading: false, error: e is ApiException ? e.message : 'Failed to load saved items'));
    }
  }

  void setFilter(SavedType? t) => emit(state.copyWith(filter: t, clearFilter: t == null));

  /// Un-saves [e] (the API toggles). Returns false when the request failed.
  Future<bool> remove(SavedEntry e) async {
    final type = e.type;
    if (type == null || state.removing.contains(e.id)) return false;
    emit(state.copyWith(removing: {...state.removing, e.id}));
    try {
      await _repo.toggle(type, e.listingId);
      if (isClosed) return true;
      final rows = state.items.where((x) => x.id != e.id).toList();
      final keep = state.filter != null && rows.any((x) => x.type == state.filter);
      emit(state.copyWith(items: rows, removing: {...state.removing}..remove(e.id), clearFilter: !keep));
      return true;
    } catch (_) {
      if (!isClosed) emit(state.copyWith(removing: {...state.removing}..remove(e.id)));
      return false;
    }
  }
}
