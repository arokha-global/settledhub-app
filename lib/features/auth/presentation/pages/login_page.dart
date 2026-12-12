import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../../data/models/login_code_models.dart';
import '../bloc/auth_bloc.dart';
import '../cubit/sign_in_cubit.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/sign_in_steps.dart';

/// Sign in or sign up with a code sent by email or WhatsApp (website: /signin).
class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.from, this.cubit});

  /// Where to go after signing in (e.g. a listing the user wanted to enquire about).
  final String? from;
  final SignInCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => cubit ?? SignInCubit(context.read<AuthBloc>().repository),
    child: _SignInFlow(from: from),
  );
}

class _SignInFlow extends StatefulWidget {
  const _SignInFlow({this.from});

  final String? from;

  @override
  State<_SignInFlow> createState() => _SignInFlowState();
}

class _SignInFlowState extends State<_SignInFlow> {
  final _identifier = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  Timer? _ticker;
  bool _newAccount = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<SignInCubit>().state;
    _identifier.text = s.identifier;
    _name.text = s.name;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final c in [_identifier, _code, _name, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  void _sync(TextEditingController c, String value) {
    if (c.text != value) c.text = value;
  }

  void _onFlowChanged(BuildContext context, SignInState s) {
    _sync(_identifier, s.identifier);
    if (s.step == SignInStep.code) {
      if (s.error != null) _code.clear();
      _startTicker(s.resendAt);
    } else {
      _code.clear();
    }
    final outcome = s.outcome;
    if (outcome != null) {
      _newAccount = outcome.isNewAccount;
      context.read<AuthBloc>().add(AuthSignedIn(outcome.user));
    }
  }

  void _startTicker(DateTime? until) {
    _ticker?.cancel();
    if (until == null || !DateTime.now().isBefore(until)) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !DateTime.now().isBefore(until)) t.cancel();
      if (mounted) setState(() {});
    });
  }

  void _onAuthChanged(BuildContext context, AuthState state) {
    if (state is! AuthAuthenticated) return;
    if (_newAccount) {
      DashboardPage.onboardingChecked = true;
      context.go(RouteNames.onboarding);
      return;
    }
    final from = widget.from;
    context.go(from != null && from.startsWith('/') ? from : RouteNames.dashboard);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<SignInCubit, SignInState>(listener: _onFlowChanged),
        BlocListener<AuthBloc, AuthState>(listener: _onAuthChanged),
      ],
      child: BlocBuilder<SignInCubit, SignInState>(
        builder: (context, s) {
          final cubit = context.read<SignInCubit>();
          final auth = context.watch<AuthBloc>().state;
          final header = _header(s);
          return PopScope(
            canPop: s.step == SignInStep.identifier,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) cubit.back();
            },
            child: AuthScaffold(
              key: ValueKey(s.step),
              eyebrow: header.$1,
              title: header.$2,
              subtitle: header.$3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (s.step != SignInStep.identifier)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: s.busy ? null : cubit.back,
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Back'),
                      ),
                    ),
                  if (s.step == SignInStep.identifier && auth is AuthUnauthenticated && auth.sessionExpired)
                    const FormBanner(message: 'Your session ended. Please sign in again.', kind: BannerKind.warning),
                  if (s.step == SignInStep.identifier && auth is AuthError) FormBanner(message: auth.message),
                  if (s.notice != null) FormBanner(message: s.notice!, kind: BannerKind.success),
                  if (s.error != null) FormBanner(message: s.error!, action: _hintAction(cubit, s.hint)),
                  switch (s.step) {
                    SignInStep.identifier => IdentifierStep(
                      state: s,
                      controller: _identifier,
                      googleLoading: auth is AuthLoading,
                    ),
                    SignInStep.code => CodeStep(state: s, controller: _code),
                    SignInStep.name => NameStep(state: s, controller: _name),
                    SignInStep.contact => ContactStep(state: s, email: _email, phone: _phone),
                    SignInStep.consent => ConsentStep(state: s),
                  },
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget? _hintAction(SignInCubit cubit, SignInHint? hint) => switch (hint) {
    SignInHint.useEmailInstead => TextButton(onPressed: cubit.useEmailInstead, child: const Text('Use my email')),
    SignInHint.signInWithContactEmail => TextButton(
      onPressed: cubit.signInWithContactEmail,
      child: const Text('Sign in with this email'),
    ),
    null => null,
  };

  static (String?, String, String?) _header(SignInState s) {
    final channel = s.challenge?.channel ?? LoginChannel.email;
    final sentTo = s.challenge?.sentTo ?? '';
    return switch (s.step) {
      SignInStep.identifier => (
        'Welcome',
        'Sign in or sign up',
        "Enter your email or mobile number and we'll send you a 6-digit code. No password needed.",
      ),
      SignInStep.code => (
        channel == LoginChannel.whatsapp ? 'Check WhatsApp' : 'Check your email',
        'Enter your code',
        channel == LoginChannel.whatsapp ? 'Sent to $sentTo on WhatsApp' : 'Sent to $sentTo by email',
      ),
      SignInStep.name => (
        'Create your account · 1 of 3',
        "What's your name?",
        'Use your full name so hosts, drivers and employers know who they are talking to.',
      ),
      SignInStep.contact when s.signupByPhone => (
        'Create your account · 2 of 3',
        "What's your email?",
        "We'll send a link to confirm it and use it for updates about your enquiries.",
      ),
      SignInStep.contact => (
        'Create your account · 2 of 3',
        'Add your mobile number',
        'Optional. Hosts and drivers can reach you faster on WhatsApp. You can add it later.',
      ),
      SignInStep.consent => (
        'Create your account · 3 of 3',
        'One last thing',
        'Please read and accept our terms to create your account.',
      ),
    };
  }
}
