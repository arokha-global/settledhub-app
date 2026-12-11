import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../data/models/financial_guide.dart';
import '../cubit/financial_cubits.dart';
import '../widgets/guidance_request.dart';

/// Financial Resources for Students (website: /loans).
class FinancialResourcesPage extends StatelessWidget {
  const FinancialResourcesPage({super.key, this.cubit});

  final FinancialHubCubit? cubit;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => (cubit ?? FinancialHubCubit())..load(), child: const _Hub());
}

class _Hub extends StatelessWidget {
  const _Hub();

  static const _helpPoints = [
    'Book a financial guidance session',
    'Ask about budgeting',
    'Ask about credit score',
    'Ask about scholarships',
    'Ask about emergency support',
  ];

  void _open(BuildContext context, FinancialCategory c) {
    final guide = c.guide;
    if (guide != null) {
      context.push(RouteNames.loansGuidePath(guide.path));
    } else {
      openExternal(context, Uri.parse('${AppConfig.websiteUrl}${c.websitePath}'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Financial resources')),
      body: BlocBuilder<FinancialHubCubit, FinancialHubState>(
        builder: (context, s) => RefreshIndicator(
          onRefresh: context.read<FinancialHubCubit>().load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'GENERAL EDUCATIONAL GUIDANCE — NOT FINANCIAL ADVICE',
                style: theme.textTheme.labelMedium?.copyWith(color: context.colors.primary),
              ),
              const SizedBox(height: 6),
              Semantics(
                header: true,
                child: Text('Financial Resources for Students', style: theme.textTheme.headlineSmall),
              ),
              const SizedBox(height: 6),
              const Text('Understand UK finances, manage your money, and explore student support options.'),
              const SizedBox(height: 16),
              if (s.loading && s.categories.isEmpty)
                for (var i = 0; i < 4; i++)
                  Container(
                    height: 96,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
              if (s.error != null)
                Card(
                  child: ListTile(
                    leading: Icon(Icons.error_outline, color: theme.colorScheme.error),
                    title: Text(s.error!),
                    trailing: TextButton(onPressed: context.read<FinancialHubCubit>().load, child: const Text('Retry')),
                  ),
                ),
              if (!s.loading && s.error == null && s.categories.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('No financial resources are available right now.', textAlign: TextAlign.center),
                ),
              for (final c in s.categories)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(c.title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(c.description),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: () => _open(context, c),
                          icon: Icon(c.guide == null ? Icons.open_in_new : Icons.arrow_forward, size: 18),
                          label: Text(c.ctaText),
                        ),
                      ],
                    ),
                  ),
                ),
              const SectionTitle('Need help understanding your finances?'),
              for (final p in _helpPoints) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('•  $p')),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => context.push(RouteNames.advisoryOf('financial')),
                child: const Text('Talk to SettledHub Advisor'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.push(RouteNames.loansGuidePath('emergency-support')),
                child: const Text('Request Financial Support Guidance'),
              ),
              const SizedBox(height: 20),
              const FinancialDisclaimer(),
            ],
          ),
        ),
      ),
    );
  }
}
