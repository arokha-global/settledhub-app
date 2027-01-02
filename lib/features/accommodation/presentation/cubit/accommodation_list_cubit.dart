import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/accommodation_model.dart';
import '../../data/models/partner_home.dart';
import '../../data/repositories/accommodation_repository.dart';

class AccommodationListState extends Equatable {
  const AccommodationListState({
    this.items = const [],
    this.partners = const [],
    this.filters = const AccommodationFilters(),
    this.total = 0,
    this.page = 0,
    this.partnerPage = 0,
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.loadingPartners = false,
    this.hasMorePartners = false,
    this.partnersFailed = false,
    this.error,
  });

  /// SettledHub's own listings, shown first.
  final List<Accommodation> items;

  /// Partner residences matching [filters], shown after [items].
  final List<PartnerHome> partners;
  final AccommodationFilters filters;
  final int total;
  final int page;
  final int partnerPage;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final bool loadingPartners;
  final bool hasMorePartners;
  final bool partnersFailed;
  final String? error;

  /// Partner homes start once every SettledHub listing is on screen.
  List<PartnerHome> get visiblePartners => hasMore && error == null ? const [] : partners;

  bool get isEmpty => items.isEmpty && partners.isEmpty;

  /// Still fetching something that will appear at the end of the list.
  bool get showsTail => (hasMore && error == null) || loadingPartners || hasMorePartners;

  AccommodationListState copyWith({
    List<Accommodation>? items,
    List<PartnerHome>? partners,
    AccommodationFilters? filters,
    int? total,
    int? page,
    int? partnerPage,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    bool? loadingPartners,
    bool? hasMorePartners,
    bool? partnersFailed,
    String? error,
    bool clearError = false,
  }) =>
      AccommodationListState(
        items: items ?? this.items,
        partners: partners ?? this.partners,
        filters: filters ?? this.filters,
        total: total ?? this.total,
        page: page ?? this.page,
        partnerPage: partnerPage ?? this.partnerPage,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        hasMore: hasMore ?? this.hasMore,
        loadingPartners: loadingPartners ?? this.loadingPartners,
        hasMorePartners: hasMorePartners ?? this.hasMorePartners,
        partnersFailed: partnersFailed ?? this.partnersFailed,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [
        items,
        partners,
        filters,
        total,
        page,
        partnerPage,
        loading,
        loadingMore,
        hasMore,
        loadingPartners,
        hasMorePartners,
        partnersFailed,
        error,
      ];
}

/// Paged, filterable accommodation list (website: /accommodation): SettledHub listings, then partner homes.
class AccommodationListCubit extends Cubit<AccommodationListState> {
  AccommodationListCubit([AccommodationRepository? repository])
      : _repository = repository ?? AccommodationRepository(),
        super(const AccommodationListState());

  /// The partner feed is rate limited, so stop where the website does.
  static const int maxPartnerPages = 3;

  final AccommodationRepository _repository;

  /// Ignores responses from a search that has since been replaced.
  int _generation = 0;

  Future<void> load({AccommodationFilters? filters}) async {
    final gen = ++_generation;
    final f = filters ?? state.filters;
    emit(state.copyWith(
      filters: f,
      loading: true,
      loadingMore: false,
      loadingPartners: false,
      hasMorePartners: false,
      partnersFailed: false,
      partnerPage: 0,
      clearError: true,
    ));
    await Future.wait([_loadOwn(gen, f), _loadPartners(gen, f, 1)]);
  }

  Future<void> _loadOwn(int gen, AccommodationFilters f) async {
    try {
      final page = await _repository.list(filters: f, page: 1);
      if (_stale(gen)) return;
      emit(state.copyWith(
        items: page.items,
        total: page.total,
        page: 1,
        hasMore: page.hasMore,
        loading: false,
      ));
    } catch (e) {
      if (_stale(gen)) return;
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> _loadPartners(int gen, AccommodationFilters f, int page) async {
    emit(state.copyWith(loadingPartners: true, partnersFailed: false));
    try {
      final location = partnerLocationFor(f);
      final previous = page == 1 ? const <PartnerHome>[] : state.partners;
      final seen = previous.map((e) => e.id).toSet();
      final result = await _repository.partnerHomes(location, page: page);
      if (_stale(gen)) return;
      emit(state.copyWith(
        partners: [...previous, ...result.items.where((e) => e.matches(f) && seen.add(e.id))],
        partnerPage: page,
        loadingPartners: false,
        hasMorePartners: result.hasMore && page < maxPartnerPages,
      ));
    } catch (_) {
      if (_stale(gen)) return;
      emit(state.copyWith(
        partners: page == 1 ? const [] : null,
        loadingPartners: false,
        hasMorePartners: false,
        partnersFailed: true,
      ));
    }
  }

  bool _stale(int gen) => gen != _generation || isClosed;

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore) return;
    if (!state.hasMore || state.error != null) {
      if (state.hasMorePartners && !state.loadingPartners) {
        await _loadPartners(_generation, state.filters, state.partnerPage + 1);
      }
      return;
    }
    final gen = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      final next = state.page + 1;
      final page = await _repository.list(filters: state.filters, page: next);
      if (_stale(gen)) return;
      final seen = state.items.map((e) => e.id).toSet();
      emit(state.copyWith(
        items: [...state.items, ...page.items.where((e) => !seen.contains(e.id))],
        total: page.total,
        page: next,
        hasMore: page.hasMore && page.items.isNotEmpty,
        loadingMore: false,
      ));
    } catch (_) {
      if (_stale(gen)) return;
      emit(state.copyWith(loadingMore: false));
    }
  }

  /// Tries the partner homes again after they failed to load.
  Future<void> retryPartners() => _loadPartners(_generation, state.filters, state.partnerPage + 1);

  void search(String text) => load(filters: state.filters.copyWith(search: text.trim()));

  void applyFilters(AccommodationFilters filters) => load(filters: filters);
}
