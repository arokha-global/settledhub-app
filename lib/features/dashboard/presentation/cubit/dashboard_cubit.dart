import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/dashboard_models.dart';
import '../../data/models/overview_models.dart';
import '../../data/repositories/dashboard_repository.dart';

class DashboardState extends Equatable {
  const DashboardState({
    this.listings = const [],
    this.notifications = const [],
    this.savedCount = 0,
    this.unreadCount,
    this.overview,
    this.loading = true,
    this.error,
  });

  final List<MyListing> listings;
  final List<AppNotification> notifications;
  final int savedCount;

  /// Server count from /v1/notifications/unread-count; falls back to the loaded page.
  final int? unreadCount;

  /// Profile completeness; null until loaded or when the overview API is unavailable.
  final DashboardOverview? overview;
  final bool loading;
  final String? error;

  int get unread => unreadCount ?? notifications.where((n) => !n.isRead).length;
  int get liveListings => listings.where((l) => l.isLive).length;
  int get totalViews => listings.fold(0, (sum, l) => sum + l.viewCount);

  DashboardState copyWith({
    List<MyListing>? listings,
    List<AppNotification>? notifications,
    int? savedCount,
    int? unreadCount,
    DashboardOverview? overview,
    bool? loading,
    String? error,
    bool clearError = false,
  }) =>
      DashboardState(
        listings: listings ?? this.listings,
        notifications: notifications ?? this.notifications,
        savedCount: savedCount ?? this.savedCount,
        unreadCount: unreadCount ?? this.unreadCount,
        overview: overview ?? this.overview,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [listings, notifications, savedCount, unreadCount, overview, loading, error];
}

/// Dashboard overview + notifications (website: /dashboard, /dashboard/notifications).
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit([DashboardRepository? repository])
      : _repository = repository ?? DashboardRepository(),
        super(const DashboardState());

  final DashboardRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final results = await Future.wait([
        _repository.myListings(),
        _repository.notifications(),
        _repository.savedCount(),
      ]);
      emit(state.copyWith(
        listings: results[0] as List<MyListing>,
        notifications: results[1] as List<AppNotification>,
        savedCount: results[2] as int,
        loading: false,
      ));
      await Future.wait([refreshUnread(), _loadOverview()]);
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> refreshUnread() async {
    try {
      final count = await _repository.unreadCount();
      if (!isClosed) emit(state.copyWith(unreadCount: count));
    } catch (_) {}
  }

  Future<void> _loadOverview() async {
    try {
      final overview = await _repository.overview();
      if (!isClosed) emit(state.copyWith(overview: overview));
    } catch (_) {}
  }

  void reset() => emit(const DashboardState(loading: false));

  void setUnread(int count) => emit(state.copyWith(unreadCount: count));

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    _setRead((x) => x.id == n.id);
    if (state.unreadCount != null && state.unreadCount! > 0) emit(state.copyWith(unreadCount: state.unreadCount! - 1));
    try {
      await _repository.markRead(n.id);
    } catch (_) {
      // Stays read locally; the next refresh shows the server's view.
    }
  }

  Future<void> markAllRead() async {
    final before = state.notifications;
    _setRead((_) => true);
    emit(state.copyWith(unreadCount: 0));
    try {
      await _repository.markAllRead();
    } catch (e) {
      emit(state.copyWith(notifications: before, error: e.toString()));
    }
  }

  void _setRead(bool Function(AppNotification) test) {
    emit(state.copyWith(
      notifications: state.notifications.map((x) => test(x) ? x.copyWith(isRead: true) : x).toList(),
    ));
  }
}
