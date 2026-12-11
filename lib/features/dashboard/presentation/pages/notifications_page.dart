import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../data/models/dashboard_models.dart';
import '../cubit/dashboard_cubit.dart';
import '../widgets/notification_bell.dart';

/// All notifications (website: /dashboard/notifications).
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardCubit>().load();
  }

  /// Opens the in-app screen for a website link when there is one.
  void _open(AppNotification n) {
    context.read<DashboardCubit>().markRead(n);
    final link = n.link;
    if (link == null) return;
    if (RegExp(r'^/(accommodation|jobs|marketplace)/[^/]+$').hasMatch(link)) {
      context.push(link);
    } else if (link == RouteNames.dashboard || link.startsWith('/dashboard/listings')) {
      context.go(RouteNames.dashboard);
    } else if (link.startsWith(RouteNames.messages)) {
      context.push(RouteNames.messages);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final cubit = context.read<DashboardCubit>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              if (state.unread > 0)
                TextButton(onPressed: cubit.markAllRead, child: const Text('Mark all read')),
            ],
          ),
          body: () {
            if (state.loading && state.notifications.isEmpty) {
              return const AppListSkeleton(count: 6, height: 84);
            }
            if (state.error != null && state.notifications.isEmpty) {
              return AppErrorView(message: state.error!, onRetry: cubit.load);
            }
            if (state.notifications.isEmpty) {
              return const AppEmptyView(
                icon: Icons.notifications_none,
                title: 'No notifications',
                message: AppStrings.notificationsEmpty,
              );
            }
            return RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.notifications.length,
                itemBuilder: (_, i) {
                  final n = state.notifications[i];
                  return NotificationTile(notification: n, onTap: () => _open(n));
                },
              ),
            );
          }(),
        );
      },
    );
  }
}
