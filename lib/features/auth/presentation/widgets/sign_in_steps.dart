import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../data/models/login_code_models.dart';
import '../cubit/sign_in_cubit.dart';
import 'auth_widgets.dart';

class IdentifierStep extends StatelessWidget {
  const IdentifierStep({super.key, required this.state, required this.controller, required this.googleLoading});

  final SignInState state;
  final TextEditingController controller;
  final bool googleLoading;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignInCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GoogleSignInSection(dividerText: 'Or use email or mobile', loading: googleLoading || state.busy),
        LabeledField(
          label: 'Email or mobile number',
          child: TextField(
            key: const Key('signin-identifier'),
            controller: controller,
            enabled: !state.busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.go,
            autocorrect: false,
            autofillHints: const [AutofillHints.email, AutofillHints.telephoneNumber],
            onChanged: cubit.setIdentifier,
            onSubmitted: (_) => cubit.requestCode(),
            decoration: InputDecoration(
              hintText: 'you@example.com or 98765 43210',
              prefixIcon: state.showCountryPicker
                  ? CountryCodeButton(value: state.countryCode, onChanged: cubit.setCountryCode)
                  : const Icon(Icons.person_outline, size: 20),
            ),
          ),
        ),
        if (state.showCountryPicker) ...[
          const SizedBox(height: 8),
          Text(
            "We'll send your code on WhatsApp.",
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.colors.textTertiary),
          ),
        ],
        const SizedBox(height: 20),
        AuthPrimaryButton(
          label: 'Continue',
          loadingLabel: 'Sending code…',
          loading: state.busy,
          onPressed: cubit.requestCode,
        ),
      ],
    );
  }
}

class CodeStep extends StatelessWidget {
  const CodeStep({super.key, required this.state, required this.controller});

  final SignInState state;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignInCubit>();
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.textTertiary);
    final whatsapp = state.challenge?.channel == LoginChannel.whatsapp;
    final at = state.resendAt;
    final wait = at == null ? 0 : at.difference(DateTime.now()).inSeconds + 1;
    final canResend = wait <= 0 || at!.isBefore(DateTime.now());
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(
            label: '6-digit code',
            child: TextField(
              key: const Key('signin-code'),
              controller: controller,
              enabled: !state.busy,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: 10),
              decoration: const InputDecoration(hintText: '••••••'),
              onChanged: (v) {
                if (v.length == 6) cubit.verifyCode(v);
              },
              onSubmitted: cubit.verifyCode,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            whatsapp
                ? 'Open WhatsApp and look for a message from SettledHub. The code works for '
                      '${state.challenge?.expiresInMinutes ?? 5} minutes.'
                : 'Check your inbox (and spam folder) for an email from SettledHub. The code works for '
                      '${state.challenge?.expiresInMinutes ?? 5} minutes.',
            style: muted,
          ),
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Continue',
            loadingLabel: 'Checking…',
            loading: state.busy,
            onPressed: () => cubit.verifyCode(controller.text),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text("Didn't get it?", style: muted),
              TextButton(
                key: const Key('signin-resend'),
                onPressed: canResend && !state.busy ? cubit.resendCode : null,
                child: Text(canResend ? 'Resend code' : 'Resend in ${wait}s'),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(whatsapp ? 'Wrong number?' : 'Wrong email?', style: muted),
              TextButton(onPressed: state.busy ? null : cubit.changeIdentifier, child: const Text('Change')),
            ],
          ),
        ],
      ),
    );
  }
}

class NameStep extends StatelessWidget {
  const NameStep({super.key, required this.state, required this.controller});

  final SignInState state;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignInCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: 'Full name',
          child: TextField(
            key: const Key('signup-name'),
            controller: controller,
            autofocus: true,
            maxLength: kNameMax,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            onChanged: cubit.setName,
            onSubmitted: (_) => cubit.submitName(),
            decoration: const InputDecoration(hintText: 'e.g. Asha Patel', counterText: ''),
          ),
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(label: 'Continue', onPressed: cubit.submitName),
      ],
    );
  }
}

class ContactStep extends StatelessWidget {
  const ContactStep({super.key, required this.state, required this.email, required this.phone});

  final SignInState state;
  final TextEditingController email;
  final TextEditingController phone;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignInCubit>();
    if (email.text != state.contactEmail) email.text = state.contactEmail;
    if (phone.text != state.contactPhone) phone.text = state.contactPhone;
    final byPhone = state.signupByPhone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (byPhone)
          AppTextField(
            key: const Key('signup-email'),
            controller: email,
            label: 'Email address',
            hint: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onChanged: cubit.setContactEmail,
            onSubmitted: (_) => cubit.submitContact(),
          )
        else
          LabeledField(
            label: 'Mobile number',
            child: TextField(
              key: const Key('signup-phone'),
              controller: phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumber],
              onChanged: cubit.setContactPhone,
              onSubmitted: (_) => cubit.submitContact(),
              decoration: InputDecoration(
                hintText: '98765 43210',
                prefixIcon: state.contactPhone.trim().startsWith('+')
                    ? const Icon(Icons.phone_outlined, size: 20)
                    : CountryCodeButton(value: state.contactCountryCode, onChanged: cubit.setContactCountryCode),
              ),
            ),
          ),
        const SizedBox(height: 20),
        AuthPrimaryButton(label: 'Continue', onPressed: cubit.submitContact),
        if (!byPhone) ...[
          const SizedBox(height: 8),
          TextButton(key: const Key('signup-skip'), onPressed: cubit.skipContact, child: const Text('Skip for now')),
        ],
      ],
    );
  }
}

class ConsentStep extends StatefulWidget {
  const ConsentStep({super.key, required this.state});

  final SignInState state;

  @override
  State<ConsentStep> createState() => _ConsentStepState();
}

class _ConsentStepState extends State<ConsentStep> {
  late final _terms = TapGestureRecognizer()..onTap = () => launchExternal(Uri.parse(AppConfig.termsUrl));
  late final _privacy = TapGestureRecognizer()..onTap = () => launchExternal(Uri.parse(AppConfig.privacyUrl));

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SignInCubit>();
    final c = context.colors;
    final s = widget.state;
    final link = TextStyle(color: c.primary, fontWeight: FontWeight.w700, decoration: TextDecoration.underline);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: s.consent ? c.primaryLight : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: s.consent ? c.primary : c.border),
          ),
          child: CheckboxListTile(
            key: const Key('signup-consent'),
            value: s.consent,
            onChanged: s.busy ? null : (v) => cubit.setConsent(v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: Text.rich(
              TextSpan(
                text: 'I agree to the SettledHub ',
                children: [
                  TextSpan(text: 'Terms of Service', style: link, recognizer: _terms),
                  const TextSpan(text: ' and '),
                  TextSpan(text: 'Privacy Policy', style: link, recognizer: _privacy),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          label: 'Create account',
          loadingLabel: 'Creating your account…',
          loading: s.busy,
          onPressed: s.consent ? cubit.completeSignup : null,
        ),
      ],
    );
  }
}

/// Label above a field, matching [AppTextField].
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14)),
      const SizedBox(height: 6),
      child,
    ],
  );
}

class CountryCodeButton extends StatelessWidget {
  const CountryCodeButton({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final country in kCountryDialCodes)
              ListTile(
                title: Text(country.name),
                trailing: Text(country.code, style: const TextStyle(fontWeight: FontWeight.w700)),
                selected: country.code == value,
                onTap: () => Navigator.pop(context, country.code),
              ),
          ],
        ),
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Country code $value',
    child: InkWell(
      key: const Key('country-code'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => _pick(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    ),
  );
}
