import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/deep_links.dart';
import '../../../app/routes/route_names.dart';
import '../../../shared/widgets/detail_widgets.dart';
import '../data/notifications_models.dart';

final _detail = RegExp(r'^/(accommodation|jobs|marketplace|events|car-rentals|advisory|local-stores|blog)/[^/]+$');

/// The in-app route for a notification's website link, or null when the app has no screen for it.
String? appRouteForLink(String link) {
  final uri = Uri.tryParse(link);
  if (uri == null) return null;
  final path = uri.path;
  if (path.startsWith(RouteNames.messages)) {
    final thread = uri.queryParameters['thread'];
    if (thread != null && thread.isNotEmpty) return RouteNames.messageThreadPath(thread);
    final segments = uri.pathSegments;
    return segments.length == 3 ? RouteNames.messageThreadPath(segments[2]) : RouteNames.messages;
  }
  if (path.startsWith(RouteNames.disputes)) {
    final segments = uri.pathSegments;
    return segments.length == 3 ? RouteNames.disputePath(segments[2]) : RouteNames.disputes;
  }
  if (path.startsWith(RouteNames.partnerHub)) return RouteNames.partnerHub;
  if (path.startsWith(RouteNames.myListings)) return RouteNames.myListings;
  if (path.startsWith(RouteNames.saved)) return RouteNames.saved;
  if (path.startsWith(RouteNames.onboarding)) return RouteNames.onboarding;
  if (path.startsWith(RouteNames.profile)) return RouteNames.profile;
  if (path == RouteNames.dashboard) return RouteNames.dashboard;
  if (_detail.hasMatch(path)) return path;
  return null;
}

Future<void> openNotificationLink(BuildContext context, String? link) async {
  if (link == null || link.isEmpty) return;
  if (isExternalLink(link)) return openExternal(context, Uri.parse(link));
  final route = appRouteForLink(link);
  if (route == null) {
    if (link.startsWith('/')) await openExternal(context, websiteUriFor(link));
    return;
  }
  if (route == RouteNames.dashboard) {
    context.go(route);
  } else {
    await context.push(route);
  }
}
