import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';

/// Launches [uri]; settledhub.com pages open in a browser tab, everything else in its own app.
Future<bool> launchExternal(Uri uri) {
  // A verified App Link would send our own website straight back into the app; a browser tab does not.
  final ownSite = uri.host == Uri.parse(AppConfig.websiteUrl).host;
  return launchUrl(uri, mode: ownSite ? LaunchMode.inAppBrowserView : LaunchMode.externalApplication);
}

/// Opens [uri] in the phone's browser / dialer / WhatsApp.
Future<void> openExternal(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await launchExternal(uri);
  if (!ok) messenger.showSnackBar(const SnackBar(content: Text('Could not open that on this phone')));
}

/// System share sheet with the listing's website link (website: Share dialog).
Future<void> shareLink(String title, String url) =>
    SharePlus.instance.share(ShareParams(text: '$title $url', subject: title));

Uri telUri(String phone) => Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), ''));

/// Icon + text row used in detail cards.
class DetailLine extends StatelessWidget {
  const DetailLine({super.key, required this.icon, required this.text, this.bold = false});

  final IconData icon;
  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 20, color: context.colors.primary)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: bold ? style?.copyWith(fontWeight: FontWeight.w700) : style),
          ),
        ],
      ),
    );
  }
}

/// Amber "Important information" box the website shows on several pages.
class InfoNotice extends StatelessWidget {
  const InfoNotice({super.key, required this.points, this.title = 'Important information'});

  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.warningLight,
        border: Border.all(color: context.colors.warningBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(Icons.info_outline, color: context.colors.warning)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(color: context.colors.textPrimary)),
                for (final p in points)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '• $p',
                      style: theme.textTheme.bodySmall?.copyWith(color: context.colors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Section heading on detail pages.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
  );
}

/// Full-screen loading / error state for a detail page that has no preview yet.
class DetailLoadingScaffold extends StatelessWidget {
  const DetailLoadingScaffold({
    super.key,
    required this.loading,
    this.error,
    required this.onRetry,
    required this.notFound,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final String notFound;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : _ErrorBody(message: error ?? notFound, onRetry: onRetry),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_outlined, size: 44, color: context.colors.textTertiary),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
        ],
      ),
    ),
  );
}
