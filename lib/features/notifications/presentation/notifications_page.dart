import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_names.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/state_views.dart';
import '../../dashboard/data/models/dashboard_models.dart';
import '../../dashboard/presentation/cubit/dashboard_cubit.dart';
import '../data/notifications_models.dart';
import 'notification_links.dart';
import 'notifications_cubits.dart';

/// Notifications (website: /dashboard/notifications): day groups, Unread tab, Preferences.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key, this.cubit});

  final NotificationsCubit? cubit;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => (cubit ?? NotificationsCubit())..load(), child: const _NotificationsView());
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView();

  void _syncBell(BuildContext context, int unread) {
    try {
      context.read<DashboardCubit>().setUnread(unread);
    } catch (_) {}
  }

  Future<void> _open(BuildContext context, AppNotification n) async {
    final cubit = context.read<NotificationsCubit>();
    cubit.markRead(n, quiet: true);
    await openNotificationLink(context, n.link);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NotificationsCubit, NotificationsState>(
      listenWhen: (a, b) =>
          (a.loading && !b.loading) || a.unreadCount != b.unreadCount || (b.notice != null && a.notice != b.notice),
      listener: (context, s) {
        _syncBell(context, s.unreadCount);
        if (s.notice != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.notice!)));
      },
      builder: (context, s) {
        final cubit = context.read<NotificationsCubit>();
        final unreadLabel = s.unreadCount > 0 ? 'Unread (${s.unreadCount > 99 ? '99+' : s.unreadCount})' : 'Unread';
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              IconButton(
                tooltip: 'Preferences',
                icon: const Icon(Icons.tune),
                onPressed: () => context.push(RouteNames.notificationPrefs),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<NotificationFilter>(
                        showSelectedIcon: false,
                        segments: [
                          const ButtonSegment(value: NotificationFilter.all, label: Text('All')),
                          ButtonSegment(value: NotificationFilter.unread, label: Text(unreadLabel)),
                        ],
                        selected: {s.filter},
                        onSelectionChanged: (v) => cubit.load(filter: v.first),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.unreadCount == 0
                            ? 'You’re all caught up.'
                            : s.unreadCount == 1
                            ? 'You have 1 unread notification.'
                            : 'You have ${s.unreadCount} unread notifications.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    if (s.unreadCount > 0)
                      TextButton(onPressed: cubit.markAllRead, child: const Text('Mark all as read')),
                  ],
                ),
              ),
              Expanded(child: _body(context, s)),
            ],
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, NotificationsState s) {
    final cubit = context.read<NotificationsCubit>();
    if (s.loading) return const AppListSkeleton(count: 6, height: 76);
    if (s.error != null) return AppErrorView(message: s.error!, onRetry: cubit.load);
    if (s.items.isEmpty) {
      return s.filter == NotificationFilter.unread
          ? const AppEmptyView(
              icon: Icons.mark_email_read_outlined,
              title: 'No unread notifications',
              message:
                  'You’ve read everything. New updates about your listings, bookings and messages will appear here.',
            )
          : AppEmptyView(
              icon: Icons.notifications_none,
              title: 'No notifications yet',
              message:
                  'When something happens with your listings, bookings, messages or account, we’ll let you know here.',
              action: FilledButton(
                onPressed: () => context.go(RouteNames.dashboard),
                child: const Text('Go to your dashboard'),
              ),
            );
    }
    final groups = groupByDay(s.items);
    return RefreshIndicator(
      onRefresh: () => cubit.load(quiet: true),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 300) cubit.loadMore();
          return false;
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            for (final g in groups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    g.label.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: context.colors.textTertiary,
                    ),
                  ),
                ),
              ),
              for (final n in g.items)
                NotificationRow(
                  notification: n,
                  onTap: () => _open(context, n),
                  onMarkRead: n.isRead ? null : () => cubit.markRead(n),
                ),
            ],
            if (s.loadingMore)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (s.moreFailed)
              Center(
                child: TextButton(onPressed: () => cubit.loadMore(retry: true), child: const Text('Try again')),
              ),
          ],
        ),
      ),
    );
  }
}

/// One notification: kind icon and label, title, message, time; unread ones are tinted.
class NotificationRow extends StatelessWidget {
  const NotificationRow({super.key, required this.notification, this.onTap, this.onMarkRead});

  final AppNotification notification;
  final VoidCallback? onTap;
  final VoidCallback? onMarkRead;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final c = context.colors;
    final theme = Theme.of(context);
    final kind = NotificationKind.of(n.type);
    final unread = !n.isRead;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: unread ? c.primaryLight : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: unread ? c.surface : c.surfaceMuted,
                  child: Icon(kind.icon, size: 18, color: c.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              kind.label.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: c.textTertiary,
                              ),
                            ),
                          ),
                          if (n.createdAt != null)
                            Text(
                              formatNotificationTime(n.createdAt!),
                              style: TextStyle(fontSize: 12, color: c.textTertiary),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        n.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                      if (n.message.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(n.message, style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary)),
                      ],
                    ],
                  ),
                ),
                if (onMarkRead != null)
                  IconButton(
                    tooltip: 'Mark as read',
                    visualDensity: VisualDensity.compact,
                    onPressed: onMarkRead,
                    icon: Icon(Icons.done, size: 18, color: c.primary),
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
