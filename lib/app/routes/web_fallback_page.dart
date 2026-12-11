import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/detail_widgets.dart';
import 'deep_links.dart';
import 'route_names.dart';

/// Shown for a link the app cannot open itself: opens it on the website in an in-app browser tab.
class WebFallbackPage extends StatefulWidget {
  const WebFallbackPage({super.key, required this.path, this.autoOpen = true});

  final String path;
  final bool autoOpen;

  @override
  State<WebFallbackPage> createState() => _WebFallbackPageState();
}

class _WebFallbackPageState extends State<WebFallbackPage> {
  Uri get _uri => websiteUriFor(widget.path);

  @override
  void initState() {
    super.initState();
    if (widget.autoOpen) WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  void _open() {
    if (mounted) openExternal(context, _uri);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.public, size: 48, color: theme.colorScheme.primary, semanticLabel: 'Website'),
              const SizedBox(height: 16),
              Text(
                'This page opens on settledhub.com',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(_uri.toString(), style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _open,
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open on website'),
              ),
              TextButton(
                onPressed: () => context.canPop() ? context.pop() : context.go(RouteNames.explore),
                child: const Text('Back to the app'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
