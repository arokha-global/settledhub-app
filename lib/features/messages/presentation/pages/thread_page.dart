import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../data/messages_models.dart';
import '../cubit/messages_cubits.dart';
import '../widgets/message_parts.dart';
import '../widgets/message_safety.dart';

/// One conversation (website: ThreadView): day dividers, load older, safety
/// tip, composer with retry, and a 15-second refresh while it is open.
class ThreadPage extends StatefulWidget {
  const ThreadPage({super.key, required this.threadId, this.cubit});

  final String threadId;
  final ThreadCubit? cubit;

  @override
  State<ThreadPage> createState() => _ThreadPageState();
}

class _ThreadPageState extends State<ThreadPage> with WidgetsBindingObserver {
  late final ThreadCubit _cubit = widget.cubit ?? ThreadCubit(widget.threadId);
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cubit.load().then((wasUnread) {
      if (wasUnread && mounted) _refreshBadge();
    });
    _startPolling();
  }

  void _refreshBadge() {
    try {
      context.read<UnreadMessagesCubit>().refresh();
    } catch (_) {}
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(kMessagesPoll, (_) => _cubit.poll());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cubit.poll();
      _startPolling();
    } else {
      _poll?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<ThreadCubit, ThreadState>(
        listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
        listener: (context, s) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.notice!))),
        builder: (context, s) {
          final t = s.thread;
          return Scaffold(
            appBar: AppBar(
              titleSpacing: 0,
              title: t == null
                  ? const Text('Conversation')
                  : Row(
                      children: [
                        ParticipantAvatar(
                          name: t.otherName,
                          url: t.otherAvatar,
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.otherName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                t.subjectTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
              actions: [
                if (t?.listingPath != null)
                  TextButton(
                    onPressed: () => context.push(t!.listingPath!),
                    child: const Text('View listing'),
                  ),
                if (t != null)
                  PopupMenuButton<bool>(
                    tooltip: 'More options',
                    onSelected: (block) => block
                        ? confirmBlock(context, _cubit, t.otherName)
                        : _cubit.setBlocked(false),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: !t.blockedByMe,
                        child: Text(
                          t.blockedByMe
                              ? 'Unblock ${t.otherName}'
                              : 'Block ${t.otherName}',
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            body: s.loading
                ? const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading messages',
                    ),
                  )
                : s.error != null
                ? AppErrorView(message: s.error!, onRetry: _cubit.load)
                : Column(
                    children: [
                      const _SafetyTip(),
                      Expanded(child: _MessageList(state: s)),
                      if (t?.blockedByMe ?? false)
                        BlockedNotice(
                          name: t!.otherName,
                          onUnblock: () => _cubit.setBlocked(false),
                        )
                      else
                        _Composer(onSend: _cubit.send),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _SafetyTip extends StatelessWidget {
  const _SafetyTip();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: c.warningLight,
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 18, color: c.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Never send deposits, rent or ID documents before you’ve verified the listing in person.',
              style: TextStyle(fontSize: 12.5, color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.state});

  final ThreadState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ThreadCubit>();
    final items = state.messages;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No messages yet. Say hello to start the conversation.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }
    final rows = <Widget>[];
    for (var i = items.length - 1; i >= 0; i--) {
      final m = items[i];
      rows.add(_Bubble(message: m));
      final older = i > 0 ? items[i - 1] : null;
      if (older == null ||
          formatDayDivider(older.createdAt) != formatDayDivider(m.createdAt)) {
        rows.add(_DayDivider(label: formatDayDivider(m.createdAt)));
      }
    }
    if (state.hasMore) {
      rows.add(
        Center(
          child: TextButton(
            onPressed: state.loadingOlder ? null : cubit.loadOlder,
            child: Text(
              state.loadingOlder ? 'Loading…' : 'Load older messages',
            ),
          ),
        ),
      );
    }
    return Semantics(
      liveRegion: true,
      child: ListView(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        children: rows,
      ),
    );
  }
}

class _DayDivider extends StatelessWidget {
  const _DayDivider({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Center(
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: context.colors.textTertiary,
        ),
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = message;
    final cubit = context.read<ThreadCubit>();
    final bg = m.mine ? c.primary : c.surfaceMuted;
    final fg = m.mine ? c.onPrimary : c.textPrimary;
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            crossAxisAlignment: m.mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Opacity(
                opacity: m.status == SendStatus.sending ? 0.7 : 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(m.mine ? 18 : 4),
                      bottomRight: Radius.circular(m.mine ? 4 : 18),
                    ),
                  ),
                  child: SelectableText(
                    m.body,
                    style: TextStyle(color: fg, height: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              switch (m.status) {
                SendStatus.sent => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatMessageTime(m.createdAt),
                      style: TextStyle(fontSize: 11, color: c.textTertiary),
                    ),
                    if (!m.mine)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: c.textTertiary,
                          textStyle: const TextStyle(fontSize: 11),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: () => showReportMessageSheet(
                          context,
                          message: m,
                          onSubmit: (reason, details) =>
                              cubit.report(m.id, reason, details),
                        ),
                        child: const Text('Report'),
                      ),
                  ],
                ),
                SendStatus.sending => Text(
                  'Sending…',
                  style: TextStyle(fontSize: 11, color: c.textTertiary),
                ),
                SendStatus.failed => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Not sent',
                      style: TextStyle(fontSize: 11, color: c.error),
                    ),
                    TextButton(
                      onPressed: () => cubit.retry(m.id),
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: () => cubit.discard(m.id),
                      child: const Text('Discard'),
                    ),
                  ],
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({required this.onSend});
  final Future<void> Function(String) onSend;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final error = messageBodyError(_text.text);
    if (error != null) return setState(() => _error = error);
    final body = _text.text;
    _text.clear();
    setState(() => _error = null);
    widget.onSend(body);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 5,
                maxLength: kMaxMessageLength,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  hintText: 'Write a message…',
                  counterText: '',
                  errorText: _error,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              tooltip: 'Send message',
              onPressed: _send,
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
