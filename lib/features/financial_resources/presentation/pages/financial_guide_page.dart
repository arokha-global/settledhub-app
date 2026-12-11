import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../data/models/financial_guide.dart';
import '../widgets/guidance_request.dart';

/// One /loans guide page (bank accounts, credit score, tax...), with the website's text.
class FinancialGuidePage extends StatelessWidget {
  const FinancialGuidePage({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final guide = FinancialGuide.byPath(path);
    final theme = Theme.of(context);
    final web = Uri.parse('${AppConfig.websiteUrl}/loans/$path');
    if (guide == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('This guide is only on the website for now.', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: () => openExternal(context, web), child: const Text('Open on website')),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(guide.title),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => shareLink(guide.title, web.toString()),
          ),
          IconButton(
            tooltip: 'Open on website',
            icon: const Icon(Icons.open_in_browser),
            onPressed: () => openExternal(context, web),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(header: true, child: Text(guide.title, style: theme.textTheme.headlineSmall)),
          const SizedBox(height: 8),
          Text(guide.intro, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          for (final s in guide.sections) ...[
            SectionTitle(s.heading),
            for (final p in s.paragraphs) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(p)),
            for (final b in s.bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(b)),
                  ],
                ),
              ),
          ],
          if (guide.offersGuidanceRequest) ...[
            const SizedBox(height: 20),
            const GuidanceRequestButton(),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => context.push(RouteNames.advisoryOf('financial')),
              child: const Text('Talk to SettledHub Advisor'),
            ),
          ],
          const SizedBox(height: 20),
          const FinancialDisclaimer(),
        ],
      ),
    );
  }
}
