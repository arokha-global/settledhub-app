import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../dashboard/data/models/dashboard_models.dart';
import '../../../dashboard/data/repositories/dashboard_repository.dart';

class MyListingsState extends Equatable {
  const MyListingsState({
    this.all = const [],
    this.module,
    this.status,
    this.search = '',
    this.loading = true,
    this.error,
    this.busy = const {},
  });

  final List<MyListing> all;
  final ListingModule? module;
  final ListingStatusGroup? status;
  final String search;
  final bool loading;
  final String? error;

  /// Ids with an action in flight.
  final Set<String> busy;

  List<MyListing> get visible {
    final q = search.trim().toLowerCase();
    return all
        .where((l) => module == null || l.module == module)
        .where((l) => status == null || l.statusGroup == status)
        .where((l) => q.isEmpty || l.title.toLowerCase().contains(q))
        .toList();
  }

  int countFor(ListingModule? m) => m == null ? all.length : all.where((l) => l.module == m).length;

  MyListingsState copyWith({
    List<MyListing>? all,
    ListingModule? module,
    bool clearModule = false,
    ListingStatusGroup? status,
    bool clearStatus = false,
    String? search,
    bool? loading,
    String? error,
    bool clearError = false,
    Set<String>? busy,
  }) => MyListingsState(
    all: all ?? this.all,
    module: clearModule ? null : (module ?? this.module),
    status: clearStatus ? null : (status ?? this.status),
    search: search ?? this.search,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    busy: busy ?? this.busy,
  );

  @override
  List<Object?> get props => [all, module, status, search, loading, error, busy];
}

/// The user's listings across modules (website: /dashboard/listings). Filters run on the device.
class MyListingsCubit extends Cubit<MyListingsState> {
  MyListingsCubit({DashboardRepository? repository})
    : _repo = repository ?? DashboardRepository(),
      super(const MyListingsState());

  final DashboardRepository _repo;
  int _generation = 0;

  Future<void> load() async {
    final gen = ++_generation;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final rows = await _repo.myListings();
      if (!isClosed && gen == _generation) emit(state.copyWith(all: rows, loading: false));
    } catch (e) {
      if (isClosed || gen != _generation) return;
      emit(state.copyWith(loading: false, error: e is ApiException ? e.message : 'Failed to load listings.'));
    }
  }

  void setModule(ListingModule? m) => emit(state.copyWith(module: m, clearModule: m == null));
  void setStatus(ListingStatusGroup? s) => emit(state.copyWith(status: s, clearStatus: s == null));
  void search(String q) => emit(state.copyWith(search: q));

  /// Website success messages; null on success, else the error to show.
  Future<String?> markSold(MyListing l) =>
      _run(l, () => _repo.setAccommodationStatus(l.id, 'SOLD'), (x) => _withStatus(x, 'SOLD'));

  Future<String?> deactivate(MyListing l) =>
      _run(l, () => _repo.setAccommodationStatus(l.id, 'ARCHIVED'), (x) => _withStatus(x, 'ARCHIVED'));

  /// Sends a draft, rejected or expired listing back for review; returns the snackbar text.
  Future<String> resubmit(MyListing l) async {
    if (state.busy.contains(l.id)) return '';
    emit(state.copyWith(busy: {...state.busy, l.id}));
    try {
      final next = await _repo.resubmit(l);
      if (isClosed) return '';
      final live = next == 'live';
      final updated = l.copyWith(status: live ? 'ACTIVE' : 'PENDING_REVIEW', clearReason: true, canResubmit: false);
      emit(
        state.copyWith(
          all: [for (final x in state.all) x.id == l.id ? updated : x],
          busy: {...state.busy}..remove(l.id),
        ),
      );
      return live ? 'Your listing is live again.' : 'Sent for review. We\'ll let you know when it\'s approved.';
    } catch (e) {
      if (isClosed) return '';
      emit(state.copyWith(busy: {...state.busy}..remove(l.id)));
      if (e is ApiException && e.statusCode == 409) {
        load();
        return 'This listing can\'t be resubmitted right now. We\'ve refreshed its status.';
      }
      return e is ApiException && e.statusCode == 403
          ? e.message
          : 'We couldn\'t resubmit this listing. Please try again.';
    }
  }

  Future<String?> delete(MyListing l) => _run(l, () => _repo.deleteListing(l), (_) => null);

  static MyListing _withStatus(MyListing l, String status) => l.copyWith(status: status);

  Future<String?> _run(MyListing l, Future<void> Function() call, MyListing? Function(MyListing) after) async {
    if (state.busy.contains(l.id)) return null;
    emit(state.copyWith(busy: {...state.busy, l.id}));
    try {
      await call();
      if (isClosed) return null;
      final rows = <MyListing>[
        for (final x in state.all)
          if (x.id != l.id) x else ?after(x),
      ];
      emit(state.copyWith(all: rows, busy: {...state.busy}..remove(l.id)));
      return null;
    } catch (e) {
      if (!isClosed) emit(state.copyWith(busy: {...state.busy}..remove(l.id)));
      return e is ApiException ? e.message : 'Failed to update listing.';
    }
  }
}
