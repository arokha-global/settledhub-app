import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../data/messages_models.dart';
import '../cubit/messages_cubits.dart';
import '../widgets/message_parts.dart';

/// Messages inbox (website: /dashboard/messages).
class InboxPage extends StatelessWidget {
  const InboxPage({super.key, this.cubit});

  final InboxCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => (cubit ?? InboxCubit())..load(),
    child: const _InboxView(),
  );
}

class _InboxView extends StatelessWidget {
  const _InboxView();

  Future<void> _open(BuildContext context, MessageThread t) async {
    await context.push(RouteNames.messageThreadPath(t.id));
    if (!context.mounted) return;
    context.read<InboxCubit>().markedRead(t.id);
    context.read<InboxCubit>().load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: BlocBuilder<InboxCubit, InboxState>(
        builder: (context, s) {
          final cubit = context.read<InboxCubit>();
          if (s.loading) return const AppListSkeleton(count: 6, height: 72);
          if (s.error != null)
            return AppErrorView(message: s.error!, onRetry: cubit.load);
          if (s.threads.isEmpty) {
            return AppEmptyView(
              icon: Icons.chat_bubble_outline,
              title: 'No conversations yet',
              message:
                  'When you message someone about a listing, or someone messages you about yours, the conversation appears here.',
              action: FilledButton(
                onPressed: () => context.go(RouteNames.accommodation),
                child: const Text('Browse accommodation'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => cubit.load(quiet: true),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: s.threads.length + (s.hasMore ? 1 : 0),
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                if (i == s.threads.length) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: OutlinedButton(
                      onPressed: s.loadingMore
                          ? null
                          : () async {
                              final error = await cubit.loadMore();
                              if (error != null && context.mounted) {
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(SnackBar(content: Text(error)));
                              }
                            },
                      child: Text(
                        s.loadingMore ? 'Loading…' : 'Load more conversations',
                      ),
                    ),
                  );
                }
                return _ThreadTile(
                  thread: s.threads[i],
                  onTap: () => _open(context, s.threads[i]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({required this.thread, required this.onTap});

  final MessageThread thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = thread;
    final c = context.colors;
    final unread = t.unreadCount > 0;
    final preview = t.blockedByMe
        ? 'You’ve blocked this person'
        : t.lastMessagePreview.isEmpty
        ? 'No messages yet'
        : (t.lastMessageMine
              ? 'You: ${t.lastMessagePreview}'
              : t.lastMessagePreview);
    return Semantics(
      label: unread ? '${t.unreadCount} unread' : null,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: ParticipantAvatar(name: t.otherName, url: t.otherAvatar),
        title: Row(
          children: [
            Expanded(
              child: Text(
                t.otherName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: unread ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatThreadTime(t.lastMessageAt),
              style: TextStyle(
                fontSize: 12,
                color: unread ? c.primary : c.textTertiary,
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                if (t.module != null) ...[
                  ModuleBadge(module: t.module!),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    t.subjectTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: unread ? c.textPrimary : c.textTertiary,
                      fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (unread)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${t.unreadCount}',
                      style: TextStyle(
                        color: c.onPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
