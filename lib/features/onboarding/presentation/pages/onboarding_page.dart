import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../platform_settings/presentation/public_settings_cubit.dart';
import '../../data/onboarding_models.dart';
import '../cubit/onboarding_cubit.dart';

/// First-login wizard (website: /dashboard/onboarding), one question per page:
/// university, city, arrival, interests, then an editable summary. `?step=` opens one step to edit.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, this.startAt, this.cubit});

  final OnboardingStep? startAt;
  final OnboardingCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => (cubit ?? OnboardingCubit(startAt: startAt))..load(),
    child: const _OnboardingView(),
  );
}

class _OnboardingView extends StatelessWidget {
  const _OnboardingView();

  void _onChange(BuildContext context, OnboardingState s) {
    final messenger = ScaffoldMessenger.of(context);
    if (s.status == OnboardingStatus.done) {
      messenger.showSnackBar(SnackBar(content: Text(s.message ?? '')));
      try {
        context.read<AuthBloc>().add(const AuthUserRefreshRequested());
        context.read<DashboardCubit>().load();
      } catch (_) {}
      context.canPop() ? context.pop() : context.go(RouteNames.dashboard);
    } else if (s.status == OnboardingStatus.ready && s.message != null && s.saving == null) {
      messenger.showSnackBar(SnackBar(content: Text(s.message!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listenWhen: (a, b) => a.status != b.status || (a.message != b.message && b.message != null),
      listener: _onChange,
      builder: (context, s) {
        final cubit = context.read<OnboardingCubit>();
        return Scaffold(
          appBar: AppBar(
            title: Text(s.editing ? 'Your details' : 'Set up your profile'),
            leading: IconButton(
              tooltip: 'Cancel',
              icon: const Icon(Icons.close),
              onPressed: () => context.canPop() ? context.pop() : context.go(RouteNames.dashboard),
            ),
          ),
          body: switch (s.status) {
            OnboardingStatus.loading || OnboardingStatus.done => const Center(child: CircularProgressIndicator()),
            OnboardingStatus.failed => AppErrorView(message: s.message ?? 'Something went wrong.', onRetry: cubit.load),
            OnboardingStatus.ready => _Wizard(state: s),
          },
          bottomNavigationBar: s.status == OnboardingStatus.ready ? _Actions(state: s) : null,
        );
      },
    );
  }
}

class _Wizard extends StatelessWidget {
  const _Wizard({required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.colors;
    final step = state.step;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        if (!state.editing)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: c.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: Text(
              'Welcome to SettledHub! Answer a few quick questions and we will tailor your dashboard.',
              style: theme.textTheme.bodyMedium?.copyWith(color: c.textPrimary),
            ),
          ),
        _Progress(current: step),
        const SizedBox(height: 24),
        Semantics(header: true, child: Text(step.title, style: theme.textTheme.headlineSmall)),
        const SizedBox(height: 6),
        Text(step.hint, style: theme.textTheme.bodyMedium?.copyWith(color: c.textTertiary)),
        const SizedBox(height: 20),
        switch (step) {
          OnboardingStep.university => _UniversityStep(state: state),
          OnboardingStep.city => _CityStep(state: state),
          OnboardingStep.arrival => _ArrivalStep(state: state),
          OnboardingStep.interests => _InterestsStep(state: state),
          OnboardingStep.review => _ReviewStep(state: state),
        },
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.current});

  final OnboardingStep current;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: 'Step ${current.index + 1} of ${OnboardingStep.values.length}: ${current.label}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (final s in OnboardingStep.values)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: s == OnboardingStep.review ? 0 : 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: s.index <= current.index ? c.primary : c.surfaceMuted,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: s == current ? FontWeight.w700 : FontWeight.w500,
                          color: s == current ? c.textPrimary : c.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);
  final String? text;

  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(text!, style: TextStyle(color: context.colors.error, fontSize: 13)),
        );
}

/// Text field with the website's datalist suggestions.
class _SuggestField extends StatelessWidget {
  const _SuggestField({
    required this.fieldKey,
    required this.initial,
    required this.options,
    required this.onChanged,
    required this.maxLength,
    this.error,
  });

  final String fieldKey;
  final String initial;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final int maxLength;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      key: ValueKey(fieldKey),
      initialValue: TextEditingValue(text: initial),
      optionsBuilder: (v) {
        final q = v.text.trim().toLowerCase();
        if (q.isEmpty) return const [];
        return options.where((o) => o.toLowerCase().contains(q));
      },
      onSelected: onChanged,
      fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
        key: Key('onboarding-$fieldKey'),
        controller: controller,
        focusNode: focus,
        maxLength: maxLength,
        textCapitalization: TextCapitalization.words,
        onChanged: onChanged,
        decoration: InputDecoration(
          counterText: '',
          errorText: null,
          enabledBorder: error == null
              ? null
              : OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: context.colors.error),
                ),
        ),
      ),
    );
  }
}

class _UniversityStep extends StatelessWidget {
  const _UniversityStep({required this.state});
  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final error = state.errors[OnboardingField.university];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('University'),
        _SuggestField(
          fieldKey: 'university',
          initial: state.values.university,
          options: kUniversityOptions,
          maxLength: kUniversityMax,
          onChanged: context.read<OnboardingCubit>().setUniversity,
          error: error,
        ),
        _ErrorText(error),
      ],
    );
  }
}

class _CityStep extends StatelessWidget {
  const _CityStep({required this.state});
  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final error = state.errors[OnboardingField.city];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('City'),
        _SuggestField(
          fieldKey: 'city',
          initial: state.values.city,
          options: kCityOptions,
          maxLength: kCityMax,
          onChanged: context.read<OnboardingCubit>().setCity,
          error: error,
        ),
        _ErrorText(error),
      ],
    );
  }
}

class _ArrivalStep extends StatelessWidget {
  const _ArrivalStep({required this.state});
  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final date = state.values.arrivalDate;
    final today = dayOnly(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('Arrival date'),
        OutlinedButton.icon(
          key: const Key('onboarding-arrival'),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor: context.colors.textPrimary,
            side: BorderSide(
              color: state.errors[OnboardingField.arrivalDate] == null ? context.colors.border : context.colors.error,
            ),
          ),
          icon: const Icon(Icons.calendar_today_outlined, size: 18),
          label: Text(date == null ? 'Choose a date' : DateFormat('d MMMM yyyy').format(date)),
          onPressed: () async {
            final first = earliestArrival(today);
            final last = latestArrival(today);
            var initial = date ?? today;
            if (initial.isBefore(first) || initial.isAfter(last)) initial = today;
            final picked = await showDatePicker(
              context: context,
              initialDate: initial,
              firstDate: first,
              lastDate: last,
              helpText: 'Arrival date',
            );
            if (picked != null) cubit.setArrival(picked);
          },
        ),
        _ErrorText(state.errors[OnboardingField.arrivalDate]),
      ],
    );
  }
}

class _InterestsStep extends StatelessWidget {
  const _InterestsStep({required this.state});
  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final settings = context.platformSettings;
    final c = context.colors;
    final shown = UserInterest.values
        .where((i) => settings.isEnabled(i.module) || state.values.interests.contains(i))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final i in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: state.values.interests.contains(i) ? c.primaryLight : c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: state.values.interests.contains(i) ? c.primary : c.border),
              ),
              child: CheckboxListTile(
                value: state.values.interests.contains(i),
                onChanged: (_) => cubit.toggleInterest(i),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(i.label, style: Theme.of(context).textTheme.titleSmall),
                subtitle: Text(i.description),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        _ErrorText(state.errors[OnboardingField.interests]),
      ],
    );
  }
}

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({required this.state});
  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final v = state.values;
    final rows = [
      (OnboardingStep.university, 'University', v.university.trim()),
      (OnboardingStep.city, 'City', v.city.trim()),
      (
        OnboardingStep.arrival,
        'Arrival date',
        v.arrivalDate == null ? '' : DateFormat('d MMMM yyyy').format(v.arrivalDate!),
      ),
      (OnboardingStep.interests, 'Interests', v.interests.map((i) => i.label).join(', ')),
    ];
    return Card(
      child: Column(
        children: [
          for (final (i, (step, label, value)) in rows.indexed) ...[
            if (i > 0) const Divider(),
            ListTile(
              title: Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: context.colors.textTertiary,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: value.isEmpty && step == OnboardingStep.arrival
                    ? Text('Not set', style: TextStyle(color: context.colors.textTertiary))
                    : value.isEmpty
                    ? Text('Missing', style: TextStyle(color: context.colors.error))
                    : Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ),
              trailing: IconButton(
                tooltip: 'Edit $label',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => cubit.edit(step),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state});
  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final busy = state.saving != null;
    final primaryLabel = state.isReview
        ? (state.editing ? 'Save changes' : 'Finish')
        : state.fromReview
        ? 'Back to summary'
        : 'Next';
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border(top: BorderSide(color: context.colors.border)),
        ),
        child: Row(
          children: [
            if (!state.editing)
              TextButton(
                onPressed: busy ? null : cubit.skip,
                child: Text(state.saving == SaveMode.skip ? 'Saving…' : 'Skip for now'),
              ),
            const Spacer(),
            if (state.step != OnboardingStep.university) ...[
              IconButton(tooltip: 'Back', onPressed: busy ? null : cubit.back, icon: const Icon(Icons.arrow_back)),
              const SizedBox(width: 4),
            ],
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(120, 48), shape: const StadiumBorder()),
              onPressed: busy ? null : (state.isReview ? cubit.finish : cubit.next),
              child: state.saving == SaveMode.finish
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.onPrimary),
                    )
                  : Text(primaryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
