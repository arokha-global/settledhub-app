import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/notifications_models.dart';
import 'notifications_cubits.dart';

/// Notification preferences (website: Preferences tab on /dashboard/notifications).
class NotificationPrefsPage extends StatelessWidget {
  const NotificationPrefsPage({super.key, this.cubit});

  final NotificationPrefsCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => (cubit ?? NotificationPrefsCubit())..load(),
    child: BlocConsumer<NotificationPrefsCubit, PrefsState>(
      listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
      listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.notice!))),
      builder: (context, s) {
        final cubit = context.read<NotificationPrefsCubit>();
        final theme = Theme.of(context);
        final c = context.colors;
        return Scaffold(
          appBar: AppBar(title: const Text('Notification preferences')),
          body: s.loading
              ? const Center(child: CircularProgressIndicator(semanticsLabel: 'Loading notification settings'))
              : s.failed || s.prefs == null
              ? AppErrorView(message: 'We couldn’t load your notification settings.', onRetry: cubit.load)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: SwitchListTile(
                        title: const Text('Email notifications'),
                        subtitle: Text(
                          s.emailsOn
                              ? 'We email you as things happen, for the categories switched on below.'
                              : 'We won’t send you notification emails. Security emails, like password resets, are always sent.',
                        ),
                        value: s.emailsOn,
                        onChanged: cubit.setEmails,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('What to notify me about', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Changes save as soon as you switch them.',
                      style: theme.textTheme.bodySmall?.copyWith(color: c.textTertiary),
                    ),
                    const SizedBox(height: 12),
                    for (final cat in NotificationCategory.values)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(cat.label, style: theme.textTheme.titleSmall),
                              const SizedBox(height: 2),
                              Text(cat.description, style: theme.textTheme.bodySmall?.copyWith(color: c.textTertiary)),
                              Row(
                                children: [
                                  for (final ch in NotificationChannel.values)
                                    Expanded(
                                      child: CheckboxListTile(
                                        contentPadding: EdgeInsets.zero,
                                        controlAffinity: ListTileControlAffinity.leading,
                                        dense: true,
                                        title: Text(ch.label),
                                        value: s.prefs!.get(cat, ch),
                                        onChanged: ch == NotificationChannel.email && !s.emailsOn
                                            ? null
                                            : (v) => cubit.setChannel(cat, ch, v ?? false),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    ),
  );
}
