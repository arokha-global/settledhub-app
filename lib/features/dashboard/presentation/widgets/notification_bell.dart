import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/dashboard_models.dart';
import '../cubit/dashboard_cubit.dart';

/// App-bar bell with the unread count.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.select<DashboardCubit, int>((c) => c.state.unread);
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () async {
        await context.push(RouteNames.notifications);
        if (context.mounted) context.read<DashboardCubit>().load();
      },
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: const Icon(Icons.notifications_none),
      ),
    );
  }
}

/// One notification row; unread ones are tinted.
class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.notification, this.onTap});

  final AppNotification notification;
  final VoidCallback? onTap;

  static IconData iconFor(String type) => switch (type) {
    'listing' => Icons.list_alt,
    'enquiry' => Icons.mail_outline,
    'message' => Icons.chat_bubble_outline,
    'booking' => Icons.event_available_outlined,
    'account' => Icons.person_outline,
    _ => Icons.notifications_none,
  };

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: n.isRead ? context.colors.surface : context.colors.primaryLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: context.colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor: n.isRead ? context.colors.surfaceMuted : context.colors.surface,
            child: Icon(iconFor(n.type), color: context.colors.primary, size: 20),
          ),
          title: Text(
            n.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 14,
              fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Text(n.message, maxLines: 3, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(Formatters.relative(n.createdAt), style: theme.textTheme.bodySmall),
            ],
          ),
          isThreeLine: true,
        ),
      ),
    );
  }
}
