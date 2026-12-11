import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../explore/presentation/pages/explore_page.dart';
import '../../data/models/dashboard_models.dart';
import '../cubit/dashboard_cubit.dart';
import '../widgets/notification_bell.dart';

/// Dashboard overview (website: /dashboard): greeting, stats, my listings, latest notifications.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardCubit>().load();
  }

  static String greeting([DateTime? now]) {
    final h = (now ?? DateTime.now()).hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthBloc>().state;
    final name = auth is AuthAuthenticated ? auth.user.firstName : '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          const ExploreButton(),
          IconButton(
            tooltip: 'Messages',
            onPressed: () => context.push(RouteNames.messages),
            icon: const Icon(Icons.chat_bubble_outline),
          ),
          const NotificationBell(),
          const SizedBox(width: 4),
        ],
      ),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          final cubit = context.read<DashboardCubit>();
          if (state.loading && state.listings.isEmpty && state.notifications.isEmpty) {
            return const AppListSkeleton(count: 3, height: 120);
          }
          if (state.error != null && state.listings.isEmpty && state.notifications.isEmpty) {
            return AppErrorView(message: state.error!, onRetry: cubit.load);
          }
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text('${greeting()}${name.isEmpty ? '' : ', $name'}', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text('Here is what is happening with your account.', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _Stat(icon: Icons.list_alt, label: 'Live listings', value: '${state.liveListings}'),
                    const SizedBox(width: 10),
                    _Stat(icon: Icons.visibility_outlined, label: 'Views', value: '${state.totalViews}'),
                    const SizedBox(width: 10),
                    _Stat(
                      icon: Icons.favorite_border,
                      label: 'Saved',
                      value: '${state.savedCount}',
                      onTap: () => context.push(RouteNames.saved),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const _QuickActions(),
                const SizedBox(height: 24),
                _SectionHeader(
                  title: 'My listings',
                  action: 'Post new',
                  onAction: () => launchUrl(
                    Uri.parse('${AppConfig.websiteUrl}/post'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                if (state.listings.isEmpty)
                  const _EmptyCard(text: 'You have not posted anything yet.')
                else
                  ...state.listings.take(5).map((l) => _ListingTile(listing: l)),
                const SizedBox(height: 24),
                _SectionHeader(
                  title: 'Notifications',
                  action: state.notifications.isEmpty ? null : 'See all',
                  onAction: () => context.push(RouteNames.notifications),
                ),
                if (state.notifications.isEmpty)
                  const _EmptyCard(text: 'No notifications yet.')
                else
                  ...state.notifications.take(3).map(
                        (n) => NotificationTile(notification: n, onTap: () => cubit.markRead(n)),
                      ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value, this.onTap});
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(height: 8),
              Text(value, style: theme.textTheme.headlineSmall),
              Text(label, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(icon, color: AppColors.primary),
                  ),
                  const SizedBox(height: 6),
                  Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        );
    return Row(
      children: [
        action(Icons.home_work_outlined, 'Find a place', () => context.go(RouteNames.accommodation)),
        action(Icons.chat_bubble_outline, 'Messages', () => context.push(RouteNames.messages)),
        action(Icons.work_outline, 'Find a job', () => context.go(RouteNames.jobs)),
        action(Icons.storefront_outlined, 'Buy & sell', () => context.go(RouteNames.marketplace)),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
            if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
          ],
        ),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ),
      );
}

class _ListingTile extends StatelessWidget {
  const _ListingTile({required this.listing});
  final MyListing listing;

  @override
  Widget build(BuildContext context) {
    final (color, bg, label) = listing.isLive
        ? (AppColors.success, AppColors.successLight, 'Live')
        : listing.isPending
            ? (AppColors.warning, AppColors.warningLight, 'In review')
            : (AppColors.textSecondary, AppColors.surfaceMuted, Formatters.label(listing.status));
    final isAccommodation = listing.listingType == 'ACCOMMODATION';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          onTap: isAccommodation && listing.isLive
              ? () => context.push(RouteNames.accommodationDetailPath(listing.id))
              : null,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 52,
              height: 52,
              child: listing.thumbnail == null
                  ? const ColoredBox(
                      color: AppColors.primaryLight,
                      child: Icon(Icons.image_outlined, color: AppColors.primary),
                    )
                  : CachedNetworkImage(imageUrl: listing.thumbnail!, fit: BoxFit.cover),
            ),
          ),
          title: Text(listing.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            [Formatters.label(listing.listingType), listing.priceDisplay, '${listing.viewCount} views']
                .whereType<String>()
                .where((s) => s.isNotEmpty)
                .join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
            child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}
