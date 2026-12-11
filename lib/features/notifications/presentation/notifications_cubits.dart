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
    this.total = 0,
    this.unreadCount = 0,
    this.loading = true,
    this.loadingMore = false,
    this.moreFailed = false,
    this.error,
    this.notice,
  });

  final NotificationFilter filter;
  final List<AppNotification> items;

  /// Server total for the current filter, adjusted for items read in the Unread tab.
  final int total;
  final int unreadCount;
  final bool loading;
  final bool loadingMore;

  /// The last next-page request failed; paging waits for "Try again".
  final bool moreFailed;
  final String? error;

  /// One-off snackbar text.
  final String? notice;

  bool get hasMore => items.length < total;

  NotificationsState copyWith({
    NotificationFilter? filter,
    List<AppNotification>? items,
    int? total,
    int? unreadCount,
    bool? loading,
    bool? loadingMore,
    bool? moreFailed,
    String? error,
    bool clearError = false,
    String? notice,
  }) => NotificationsState(
    filter: filter ?? this.filter,
    items: items ?? this.items,
    total: total ?? this.total,
    unreadCount: unreadCount ?? this.unreadCount,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    moreFailed: moreFailed ?? this.moreFailed,
    error: clearError ? null : (error ?? this.error),
    notice: notice,
  );

  @override
  List<Object?> get props => [filter, items, total, unreadCount, loading, loadingMore, moreFailed, error, notice];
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
    emit(
      state.copyWith(
        filter: f,
        loading: !quiet,
        items: quiet ? null : const [],
        loadingMore: false,
        moreFailed: false,
        clearError: true,
      ),
    );
    try {
      final page = await _repo.page(1, f);
      if (id != _request || isClosed) return;
      emit(state.copyWith(items: page.items, total: page.total, unreadCount: page.unreadCount, loading: false));
    } catch (e) {
      if (id != _request || isClosed) return;
      emit(
        state.copyWith(loading: false, error: e is ApiException ? e.message : 'We couldn’t load your notifications.'),
      );
    }
  }

  /// Next page by how many items are already shown, merged by id, so reading items
  /// in the Unread tab (which shrinks the server's list) never skips any.
  Future<void> loadMore({bool retry = false}) async {
    if (state.loadingMore || !state.hasMore || (state.moreFailed && !retry)) return;
    final id = _request;
    emit(state.copyWith(loadingMore: true, moreFailed: false));
    try {
      final page = await _repo.page(state.items.length ~/ NotificationsRepository.perPage + 1, state.filter);
      if (isClosed) return;
      if (id != _request) return emit(state.copyWith(loadingMore: false));
      final known = {for (final n in state.items) n.id};
      final fresh = page.items.where((n) => !known.contains(n.id)).toList();
      emit(
        state.copyWith(
          items: [...state.items, ...fresh],
          total: fresh.isEmpty ? state.items.length : page.total,
          unreadCount: page.unreadCount,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(loadingMore: false, moreFailed: true, notice: 'We couldn’t load your notifications.'));
      }
    }
  }

  /// Marks one read straight away; [quiet] skips the error message (opening a link).
  Future<void> markRead(AppNotification n, {bool quiet = false}) async {
    if (n.isRead) return;
    final index = state.items.indexWhere((x) => x.id == n.id);
    _apply((x) => x.id == n.id, state.unreadCount - 1);
    try {
      await _repo.markRead(n.id);
    } catch (_) {
      if (isClosed) return;
      final items = [...state.items];
      final at = items.indexWhere((x) => x.id == n.id);
      if (at >= 0) {
        items[at] = n;
      } else if (state.filter == NotificationFilter.unread) {
        items.insert(index < 0 || index > items.length ? items.length : index, n);
      }
      emit(
        state.copyWith(
          items: items,
          total: at < 0 && state.filter == NotificationFilter.unread ? state.total + 1 : null,
          unreadCount: state.unreadCount + 1,
          notice: quiet ? null : 'We couldn’t mark that as read. Please try again.',
        ),
      );
    }
  }

  Future<void> markAllRead() async {
    _apply((_) => true, 0);
    try {
      await _repo.markAllRead();
      if (!isClosed) emit(state.copyWith(notice: 'All notifications marked as read.'));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(notice: 'We couldn’t mark your notifications as read. Please try again.'));
      await load(quiet: true);
    }
  }

  void _apply(bool Function(AppNotification) test, int unread) {
    if (state.filter == NotificationFilter.unread) {
      final items = state.items.where((x) => !test(x)).toList();
      final removed = state.items.length - items.length;
      emit(state.copyWith(items: items, total: state.total - removed, unreadCount: unread < 0 ? 0 : unread));
    } else {
      final items = [for (final x in state.items) test(x) ? x.copyWith(isRead: true) : x];
      emit(state.copyWith(items: items, unreadCount: unread < 0 ? 0 : unread));
    }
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

  int _seq = 0;

  Future<void> setChannel(NotificationCategory c, NotificationChannel ch, bool value) async {
    final current = state.prefs;
    if (current == null) return;
    final seq = ++_seq;
    emit(state.copyWith(prefs: current.set(c, ch, value)));
    try {
      final saved = await _repo.updatePref(c, ch, value);
      if (!isClosed && seq == _seq) emit(state.copyWith(prefs: saved));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(prefs: state.prefs!.set(c, ch, !value), notice: _saveError));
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
