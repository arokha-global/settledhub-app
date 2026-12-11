import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../dashboard/data/models/dashboard_models.dart';
import '../../../platform_settings/data/public_settings.dart';
import '../../../platform_settings/presentation/public_settings_cubit.dart';

/// In-app edit form route for [l], when the app has one.
String? editPathFor(MyListing l) => switch (l.module) {
  ListingModule.accommodation => RouteNames.editAccommodationPath(l.id),
  ListingModule.marketplace => RouteNames.editMarketplacePath(l.id),
  _ => null,
};

/// Asks what to post. Returns true when a listing was submitted in the app.
Future<bool> showPostListingSheet(BuildContext context) async {
  final settings = context.read<PublicSettingsCubit?>()?.state ?? PublicSettings.defaults;
  final route = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('What would you like to post?', style: Theme.of(ctx).textTheme.titleMedium),
          ),
          if (settings.isEnabled(PlatformModule.accommodation))
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Accommodation'),
              subtitle: const Text('A room, flat or house, or a flatmate wanted'),
              onTap: () => Navigator.pop(ctx, RouteNames.postAccommodation),
            ),
          if (settings.isEnabled(PlatformModule.marketplace))
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Marketplace item'),
              subtitle: const Text('Sell something to other students'),
              onTap: () => Navigator.pop(ctx, RouteNames.postMarketplace),
            ),
          ListTile(
            leading: const Icon(Icons.open_in_new),
            title: Text(settings.isEnabled(PlatformModule.jobs) ? 'Jobs, events and more' : 'Events and more'),
            subtitle: const Text('Opens settledhub.com'),
            onTap: () => Navigator.pop(ctx, ''),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (route == null || !context.mounted) return false;
  if (route.isEmpty) {
    await openExternal(context, Uri.parse('${AppConfig.websiteUrl}/post'));
    return false;
  }
  return await context.push<bool>(route) == true;
}
