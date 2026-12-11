import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/models/financial_guide.dart';
import '../../data/repositories/financial_resources_repository.dart';
import '../cubit/financial_cubits.dart';

class FinancialDisclaimer extends StatelessWidget {
  const FinancialDisclaimer({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: context.colors.primaryLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: context.colors.primary),
          SizedBox(width: 10),
          Expanded(child: Text(kFinancialDisclaimerLong)),
        ],
      ),
    ),
  );
}

/// "Request Financial Support Guidance"; signed-out users are sent to sign in first, as on the website.
class GuidanceRequestButton extends StatelessWidget {
  const GuidanceRequestButton({super.key, this.repository});

  final FinancialResourcesRepository? repository;

  static const _label = 'Request Financial Support Guidance';

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthBloc>().state is AuthAuthenticated;
    if (!signedIn) {
      return FilledButton(
        onPressed: () => context.push(RouteNames.signInFrom(RouteNames.loansGuidePath('emergency-support'))),
        child: Text('Sign in to ${_label.toLowerCase()}'),
      );
    }
    return FilledButton(
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => BlocProvider(
          create: (_) => GuidanceRequestCubit(repository: repository),
          child: const GuidanceRequestSheet(),
        ),
      ),
      child: const Text(_label),
    );
  }
}

class GuidanceRequestSheet extends StatelessWidget {
  const GuidanceRequestSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GuidanceRequestCubit, GuidanceRequestState>(
      listenWhen: (a, b) => a.status != b.status && b.status == GuidanceStatus.sent,
      listener: (context, _) {
        Navigator.of(context).pop();
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(const SnackBar(content: Text('Request sent. Our team will follow up.')));
      },
      builder: (context, s) {
        final c = context.read<GuidanceRequestCubit>();
        final sending = s.status == GuidanceStatus.sending;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text('Financial support guidance', style: Theme.of(context).textTheme.titleLarge),
                ),
                const SizedBox(height: 6),
                const Text('We do not guarantee funding or outcomes. This form is for guidance requests only.'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: s.topic,
                  decoration: const InputDecoration(labelText: 'Topic'),
                  items: [for (final t in kGuidanceTopics) DropdownMenuItem(value: t, child: Text(t))],
                  onChanged: sending ? null : (v) => v == null ? null : c.setTopic(v),
                ),
                const SizedBox(height: 14),
                TextField(
                  enabled: !sending,
                  minLines: 4,
                  maxLines: 6,
                  maxLength: 5000,
                  onChanged: c.setMessage,
                  decoration: InputDecoration(
                    labelText: 'Message',
                    alignLabelWithHint: true,
                    hintText: 'Describe your situation. Do not include bank card numbers or credit report details.',
                    hintMaxLines: 3,
                    errorText: s.error,
                    errorMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: s.contact,
                  decoration: const InputDecoration(labelText: 'Preferred contact'),
                  items: [
                    for (final e in kContactMethods.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: sending ? null : (v) => v == null ? null : c.setContact(v),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: sending ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: sending ? null : c.submit,
                        child: Text(sending ? 'Sending…' : 'Submit'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
