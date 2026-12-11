import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/models/overview_models.dart';

/// "Your profile" checklist (website: ProfileCompleteness on /dashboard).
class ProfileCompletenessCard extends StatelessWidget {
  const ProfileCompletenessCard({super.key, required this.overview});

  final DashboardOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.colors;
    final o = overview;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Semantics(
                  label: 'Profile completeness ${o.percent}%',
                  child: ExcludeSemantics(
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: o.percent / 100,
                            strokeWidth: 5,
                            backgroundColor: c.surfaceMuted,
                          ),
                          Center(
                            child: Text(
                              '${o.percent}%',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your profile', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(o.summary, style: theme.textTheme.bodySmall?.copyWith(color: c.textTertiary)),
                    ],
                  ),
                ),
              ],
            ),
            if (o.missing.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final item in o.missing.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(item.icon, color: c.primary),
                  title: Text(item.title, style: theme.textTheme.titleSmall),
                  subtitle: Text(item.hint),
                  trailing: item.route == null ? null : const Icon(Icons.chevron_right),
                  onTap: item.route == null ? null : () => context.push(item.route!),
                ),
            ],
            if (o.done.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final item in o.done)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 14, color: c.success),
                        const SizedBox(width: 4),
                        Text(item.doneLabel, style: TextStyle(fontSize: 12, color: c.textSecondary)),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
