import '../../core/config/app_config.dart';
import '../../features/financial_resources/data/models/financial_guide.dart';
import 'route_names.dart';

/// Paths App Links / Universal Links send to the app (also in AndroidManifest.xml and
/// docs/deep-links/apple-app-site-association). Keep the three in step.
const List<String> kLinkedPrefixes = [
  '/accommodation',
  '/jobs',
  '/marketplace',
  '/events',
  '/local-stores',
  '/car-rentals',
  '/advisory',
  '/loans',
  '/blog',
  '/airport-pickup',
  '/dashboard/saved',
  '/dashboard/listings',
  '/dashboard/messages',
  '/dashboard/notifications',
];

/// Website pages under a linked prefix that the app has no screen for.
/// Their paths would otherwise match an app route with the wrong meaning (e.g. "partner" as an id).
bool isWebOnlyPath(String path) {
  final p = path.length > 1 && path.endsWith('/') ? path.substring(0, path.length - 1) : path;
  final s = p.split('/').where((x) => x.isNotEmpty).toList();
  if (s.isEmpty) return false;
  switch (s.first) {
    case 'accommodation':
      // Partner homes open in the app by number: /accommodation/partner/2051.
      return s.length > 1 && s[1] == 'partner' && (s.length != 3 || int.tryParse(s[2]) == null);
    case 'car-rentals':
      return s.length > 1 && s[1] == 'new-listing';
    case 'blog':
      return s.length > 1 && (s[1] == 'preview' || s[1] == 's');
    case 'loans':
      return s.length > 2 || (s.length == 2 && FinancialGuide.byPath(s[1]) == null);
    case 'airport-pickup':
      return s.length > 1 && s[1] != 'request';
    case 'dashboard':
      return s.length > 2 && s[1] == 'listings';
  }
  return false;
}

/// Route that hands [uri] back to the website.
String webFallbackLocation(Uri uri) => Uri(
  path: RouteNames.webFallback,
  queryParameters: {'path': uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path},
).toString();

/// The website address for an app path ("/blog/preview/x" -> https://settledhub.com/blog/preview/x).
Uri websiteUriFor(String path) => Uri.parse('${AppConfig.websiteUrl}${path.startsWith('/') ? path : '/$path'}');
