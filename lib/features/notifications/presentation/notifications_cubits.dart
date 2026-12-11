import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_client.dart';
import '../../dashboard/data/models/dashboard_models.dart';
import '../data/notifications_models.dart';
import '../data/notifications_repository.dart';

class NotificationsState extends Equatable {
  const NotificationsState({
    this.filter = NotificationFilter.all,
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
    this.unreadCount = 0,
    this.loading = true,
    this.loadingMore = false,
    this.error,
    this.notice,
  });

  final NotificationFilter filter;
  final List<AppNotification> items;
  final int page;
  final int totalPages;
  final int unreadCount;
  final bool loading;
  final bool loadingMore;
  final String? error;

  /// One-off snackbar text.
  final String? notice;

  bool get hasMore => page < totalPages;

  NotificationsState copyWith({
    NotificationFilter? filter,
    List<AppNotification>? items,
    int? page,
    int? totalPages,
    int? unreadCount,
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
    String? notice,
  }) => NotificationsState(
    filter: filter ?? this.filter,
    items: items ?? this.items,
    page: page ?? this.page,
    totalPages: totalPages ?? this.totalPages,
    unreadCount: unreadCount ?? this.unreadCount,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    error: clearError ? null : (error ?? this.error),
    notice: notice,
  );

  @override
  List<Object?> get props => [filter, items, page, totalPages, unreadCount, loading, loadingMore, error, notice];
}

/// Website NotificationsView: All / Unread tabs, paging, mark read.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({NotificationsRepository? repository})
    : _repo = repository ?? NotificationsRepository(),
      super(const NotificationsState());

  final NotificationsRepository _repo;
  int _request = 0;

  Future<void> load({NotificationFilter? filter, bool quiet = false}) async {
    final f = filter ?? state.filter;
    final id = ++_request;
    emit(state.copyWith(filter: f, loading: !quiet, items: quiet ? null : const [], page: 1, clearError: true));
    try {
      final page = await _repo.page(1, f);
      if (id != _request || isClosed) return;
      emit(
        state.copyWith(items: page.items, totalPages: page.totalPages, unreadCount: page.unreadCount, loading: false),
      );
    } catch (e) {
      if (id != _request || isClosed) return;
      emit(
        state.copyWith(loading: false, error: e is ApiException ? e.message : 'We couldn’t load your notifications.'),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.loadingMore || !state.hasMore) return;
    final id = _request;
    emit(state.copyWith(loadingMore: true));
    try {
      final next = state.page + 1;
      final page = await _repo.page(next, state.filter);
      if (id != _request || isClosed) return;
      final known = {for (final n in state.items) n.id};
      emit(
        state.copyWith(
          items: [...state.items, ...page.items.where((n) => !known.contains(n.id))],
          page: next,
          totalPages: page.totalPages,
          unreadCount: page.unreadCount,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (!isClosed) emit(state.copyWith(loadingMore: false, notice: 'We couldn’t load your notifications.'));
    }
  }

  /// Marks one read straight away; [quiet] skips the error message (opening a link).
  Future<void> markRead(AppNotification n, {bool quiet = false}) async {
    if (n.isRead) return;
    final before = state;
    _apply((x) => x.id == n.id, state.unreadCount - 1);
    try {
      await _repo.markRead(n.id);
    } catch (_) {
      if (isClosed) return;
      emit(before.copyWith(notice: quiet ? null : 'We couldn’t mark that as read. Please try again.'));
    }
  }

  Future<void> markAllRead() async {
    final before = state;
    _apply((_) => true, 0);
    try {
      await _repo.markAllRead();
      if (!isClosed) emit(state.copyWith(notice: 'All notifications marked as read.'));
    } catch (_) {
      if (!isClosed) {
        emit(before.copyWith(notice: 'We couldn’t mark your notifications as read. Please try again.'));
      }
    }
  }

  void _apply(bool Function(AppNotification) test, int unread) {
    final items = state.filter == NotificationFilter.unread
        ? state.items.where((x) => !test(x)).toList()
        : [for (final x in state.items) test(x) ? x.copyWith(isRead: true) : x];
    emit(state.copyWith(items: items, unreadCount: unread < 0 ? 0 : unread));
  }
}

class PrefsState extends Equatable {
  const PrefsState({this.prefs, this.emailsOn = true, this.loading = true, this.failed = false, this.notice});

  final NotificationPrefs? prefs;
  final bool emailsOn;
  final bool loading;
  final bool failed;
  final String? notice;

  PrefsState copyWith({NotificationPrefs? prefs, bool? emailsOn, bool? loading, bool? failed, String? notice}) =>
      PrefsState(
        prefs: prefs ?? this.prefs,
        emailsOn: emailsOn ?? this.emailsOn,
        loading: loading ?? this.loading,
        failed: failed ?? this.failed,
        notice: notice,
      );

  @override
  List<Object?> get props => [prefs, emailsOn, loading, failed, notice];
}

/// Website NotificationPreferences: email switch plus per-category channels, saved on change.
class NotificationPrefsCubit extends Cubit<PrefsState> {
  NotificationPrefsCubit({NotificationsRepository? repository})
    : _repo = repository ?? NotificationsRepository(),
      super(const PrefsState());

  final NotificationsRepository _repo;

  static const _saveError = 'We couldn’t save that change. Please try again.';

  Future<void> load() async {
    emit(state.copyWith(loading: true, failed: false));
    try {
      final results = await Future.wait([_repo.prefs(), _repo.emailsEnabled()]);
      if (isClosed) return;
      emit(state.copyWith(prefs: results[0] as NotificationPrefs, emailsOn: results[1] as bool, loading: false));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(loading: false, failed: true));
    }
  }

  Future<void> setChannel(NotificationCategory c, NotificationChannel ch, bool value) async {
    final before = state.prefs;
    if (before == null) return;
    emit(state.copyWith(prefs: before.set(c, ch, value)));
    try {
      final saved = await _repo.updatePref(c, ch, value);
      if (!isClosed) emit(state.copyWith(prefs: saved));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(prefs: before, notice: _saveError));
    }
  }

  Future<void> setEmails(bool enabled) async {
    final before = state.emailsOn;
    emit(state.copyWith(emailsOn: enabled));
    try {
      await _repo.setEmailsEnabled(enabled);
      if (!isClosed) {
        emit(state.copyWith(notice: enabled ? 'Email notifications turned on.' : 'Email notifications turned off.'));
      }
    } catch (_) {
      if (!isClosed) emit(state.copyWith(emailsOn: before, notice: _saveError));
    }
  }
}
