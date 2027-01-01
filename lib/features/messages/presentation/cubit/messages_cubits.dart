import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../data/messages_models.dart';
import '../../data/messages_repository.dart';

// ----- Inbox ------------------------------------------------------------------

class InboxState extends Equatable {
  const InboxState({
    this.threads = const [],
    this.loading = true,
    this.loadingMore = false,
    this.hasMore = false,
    this.page = 1,
    this.error,
  });

  final List<MessageThread> threads;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final int page;
  final String? error;

  InboxState copyWith({
    List<MessageThread>? threads,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    int? page,
    String? error,
    bool clearError = false,
  }) => InboxState(
    threads: threads ?? this.threads,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    hasMore: hasMore ?? this.hasMore,
    page: page ?? this.page,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [
    threads,
    loading,
    loadingMore,
    hasMore,
    page,
    error,
  ];
}

/// Conversation list (website: ConversationList + MessagesInbox).
class InboxCubit extends Cubit<InboxState> {
  InboxCubit({MessagesRepository? repository})
    : _repo = repository ?? MessagesRepository(),
      super(const InboxState());

  final MessagesRepository _repo;
  int _request = 0;

  /// First page; [quiet] keeps the list on screen (polling and pull-to-refresh).
  Future<void> load({bool quiet = false}) async {
    final id = ++_request;
    if (!quiet) emit(state.copyWith(loading: true, clearError: true));
    try {
      final page = await _repo.threads();
      if (id != _request || isClosed) return;
      final fresh = {for (final t in page.items) t.id};
      final older = state.page > 1
          ? state.threads.where((t) => !fresh.contains(t.id))
          : const <MessageThread>[];
      final merged = [...page.items, ...older]
        ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
      emit(
        state.copyWith(
          threads: merged,
          loading: false,
          hasMore: state.page > 1 ? state.hasMore : page.hasMore,
          clearError: true,
        ),
      );
    } catch (_) {
      if (id != _request || isClosed) return;
      if (quiet && state.threads.isNotEmpty) return;
      emit(
        state.copyWith(
          loading: false,
          error: 'We couldn’t load your conversations.',
        ),
      );
    }
  }

  Future<String?> loadMore() async {
    if (state.loadingMore || !state.hasMore) return null;
    emit(state.copyWith(loadingMore: true));
    try {
      final next = state.page + 1;
      final page = await _repo.threads(page: next);
      if (isClosed) return null;
      final known = {for (final t in state.threads) t.id};
      emit(
        state.copyWith(
          threads: [
            ...state.threads,
            ...page.items.where((t) => !known.contains(t.id)),
          ],
          page: next,
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
      return null;
    } catch (_) {
      if (!isClosed) emit(state.copyWith(loadingMore: false));
      return 'We couldn’t load more conversations. Please try again.';
    }
  }

  void markedRead(String threadId) => emit(
    state.copyWith(
      threads: [for (final t in state.threads) t.id == threadId ? t.read() : t],
    ),
  );
}

// ----- Thread -----------------------------------------------------------------

class ThreadState extends Equatable {
  const ThreadState({
    this.thread,
    this.messages = const [],
    this.loading = true,
    this.loadingOlder = false,
    this.hasMore = false,
    this.error,
    this.notice,
  });

  final MessageThread? thread;

  /// Oldest first, local (sending / failed) messages last.
  final List<ChatMessage> messages;
  final bool loading;
  final bool loadingOlder;
  final bool hasMore;

  /// Blocking load error.
  final String? error;

  /// One-off message for a snackbar (send or load-older failure).
  final String? notice;

  ThreadState copyWith({
    MessageThread? thread,
    List<ChatMessage>? messages,
    bool? loading,
    bool? loadingOlder,
    bool? hasMore,
    String? error,
    bool clearError = false,
    String? notice,
  }) => ThreadState(
    thread: thread ?? this.thread,
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    hasMore: hasMore ?? this.hasMore,
    error: clearError ? null : (error ?? this.error),
    notice: notice,
  );

  @override
  List<Object?> get props => [
    thread,
    messages,
    loading,
    loadingOlder,
    hasMore,
    error,
    notice,
  ];
}

/// One conversation (website: ThreadView and its chat reducer).
class ThreadCubit extends Cubit<ThreadState> {
  ThreadCubit(
    this.threadId, {
    MessagesRepository? repository,
    DateTime Function()? clock,
  }) : _repo = repository ?? MessagesRepository(),
       _clock = clock ?? DateTime.now,
       super(const ThreadState());

  final String threadId;
  final MessagesRepository _repo;
  final DateTime Function() _clock;
  int _localSeq = 0;

  List<ChatMessage> get _confirmed =>
      state.messages.where((m) => !m.isLocal).toList();
  List<ChatMessage> get _pending =>
      state.messages.where((m) => m.isLocal).toList();

  static List<ChatMessage> _merge(
    Iterable<ChatMessage> a,
    Iterable<ChatMessage> b,
  ) {
    final byId = <String, ChatMessage>{
      for (final m in a) m.id: m,
      for (final m in b) m.id: m,
    };
    return byId.values.toList()..sort((x, y) {
      final c = x.createdAt.compareTo(y.createdAt);
      return c != 0 ? c : x.id.compareTo(y.id);
    });
  }

  /// Loads the thread and newest messages, then marks it read. Returns true when it was unread.
  Future<bool> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final results = await Future.wait([
        _repo.thread(threadId),
        _repo.messages(threadId),
      ]);
      if (isClosed) return false;
      final thread = results[0] as MessageThread;
      final page = results[1] as MessagesPage<ChatMessage>;
      emit(
        state.copyWith(
          thread: thread,
          messages: [..._merge(const [], page.items), ..._pending],
          hasMore: page.hasMore,
          loading: false,
        ),
      );
      if (thread.unreadCount > 0) {
        try {
          await _repo.markRead(threadId);
        } catch (_) {}
        return true;
      }
      return false;
    } catch (e) {
      if (!isClosed) {
        emit(
          state.copyWith(
            loading: false,
            error: e is ApiException && e.statusCode == 404
                ? 'This conversation is no longer available.'
                : 'We couldn’t load this conversation.',
          ),
        );
      }
      return false;
    }
  }

  /// Picks up new replies (every 15 s while the screen is open, as on the website).
  Future<void> poll() async {
    if (state.loading || state.error != null) return;
    try {
      final page = await _repo.messages(threadId);
      if (isClosed) return;
      final before = _confirmed.length;
      final merged = _merge(_confirmed, page.items);
      if (merged.length == before) return;
      emit(state.copyWith(messages: [...merged, ..._pending]));
      try {
        await _repo.markRead(threadId);
      } catch (_) {}
    } catch (_) {}
  }

  Future<void> loadOlder() async {
    final oldest = _confirmed.firstOrNull;
    if (state.loadingOlder || !state.hasMore || oldest == null) return;
    emit(state.copyWith(loadingOlder: true));
    try {
      final page = await _repo.messages(threadId, before: oldest.id);
      if (isClosed) return;
      emit(
        state.copyWith(
          messages: [..._merge(page.items, _confirmed), ..._pending],
          hasMore: page.hasMore,
          loadingOlder: false,
        ),
      );
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            loadingOlder: false,
            notice: 'We couldn’t load older messages. Please try again.',
          ),
        );
      }
    }
  }

  /// Shows the message straight away and replaces it with the server copy once sent.
  Future<void> send(String text) async {
    final local = ChatMessage(
      id: 'local-${_localSeq++}',
      body: text.trim(),
      createdAt: _clock(),
      mine: true,
      status: SendStatus.sending,
    );
    emit(state.copyWith(messages: [...state.messages, local]));
    await _deliver(local);
  }

  Future<void> retry(String localId) async {
    final m = state.messages.where((x) => x.id == localId).firstOrNull;
    if (m == null) return;
    _replace(localId, m.withStatus(SendStatus.sending));
    await _deliver(m);
  }

  Future<void> report(
    String messageId,
    MessageReportReason reason,
    String details,
  ) => _repo.report(threadId, messageId, reason, details: details);

  /// Blocks or unblocks the other person; the notice says how it went.
  Future<void> setBlocked(bool blocked) async {
    final t = state.thread;
    if (t == null) return;
    try {
      await _repo.setBlocked(threadId, blocked);
      if (isClosed) return;
      emit(
        state.copyWith(
          thread: (state.thread ?? t).withBlocked(blocked),
          notice: blocked
              ? 'You’ve blocked ${t.otherName}.'
              : 'You’ve unblocked ${t.otherName}.',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          notice: sendErrorMessage(
            e,
            blocked
                ? 'We couldn’t block this person. Please try again.'
                : 'We couldn’t unblock this person. Please try again.',
          ),
        ),
      );
    }
  }

  void discard(String localId) => emit(
    state.copyWith(
      messages: state.messages.where((m) => m.id != localId).toList(),
    ),
  );

  Future<void> _deliver(ChatMessage local) async {
    try {
      final sent = await _repo.send(threadId, local.body);
      if (isClosed) return;
      final rest = state.messages.where((m) => m.id != local.id);
      emit(
        state.copyWith(
          messages: [
            ..._merge(rest.where((m) => !m.isLocal), [sent]),
            ...rest.where((m) => m.isLocal),
          ],
        ),
      );
    } catch (e) {
      if (isClosed) return;
      _replace(local.id, local.withStatus(SendStatus.failed));
      emit(
        state.copyWith(
          notice: sendErrorMessage(
            e,
            'Your message wasn’t sent. Use Retry to try again.',
          ),
        ),
      );
    }
  }

  void _replace(String id, ChatMessage m) => emit(
    state.copyWith(
      messages: [for (final x in state.messages) x.id == id ? m : x],
    ),
  );
}

// ----- Unread badge -----------------------------------------------------------

/// Unread message count for the Dashboard tab badge (website: navbar badge).
class UnreadMessagesCubit extends Cubit<int> {
  UnreadMessagesCubit({MessagesRepository? repository})
    : _repo = repository ?? MessagesRepository(),
      super(0);

  final MessagesRepository _repo;

  Future<void> refresh() async {
    try {
      final n = await _repo.unreadCount();
      if (!isClosed) emit(n);
    } catch (_) {}
  }

  void clear() => emit(0);
}
