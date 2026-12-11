import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_widgets.dart';

/// Email + password sign-in (website: /signin).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.from});

  /// Where to go after signing in (e.g. a listing the user wanted to enquire about).
  final String? from;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _resending = false;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _info = null);
    context.read<AuthBloc>().add(AuthLoginRequested(email: _email.text, password: _password.text));
  }

  Future<void> _resend(String email) async {
    setState(() => _resending = true);
    try {
      await context.read<AuthBloc>().repository.resendVerification(email: email);
      if (mounted) setState(() => _info = 'Verification email sent to $email.');
    } catch (e) {
      if (mounted) setState(() => _info = e.toString());
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          final from = widget.from;
          context.go(from != null && from.startsWith('/') ? from : RouteNames.dashboard);
        }
      },
      builder: (context, state) {
        final loading = state is AuthLoading;
        return AuthScaffold(
          title: AppStrings.signInTitle,
          subtitle: AppStrings.signInSubtitle,
          footer: AuthSwitchLink(
            text: "Don't have an account?",
            action: 'Sign up',
            onTap: () => context.go(RouteNames.signUp),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state is AuthUnauthenticated && state.sessionExpired)
                  const FormBanner(
                    message: 'Your session ended. Please sign in again.',
                    kind: BannerKind.warning,
                  ),
                if (state is AuthError)
                  FormBanner(
                    message: state.message,
                    kind: state.needsVerification ? BannerKind.warning : BannerKind.error,
                    action: state.needsVerification && state.email != null
                        ? TextButton(
                            onPressed: _resending ? null : () => _resend(state.email!),
                            child: Text(_resending ? 'Sending…' : 'Resend verification email'),
                          )
                        : null,
                  ),
                if (_info != null) FormBanner(message: _info!, kind: BannerKind.success),
                GoogleSignInSection(dividerText: 'Or sign in with email', loading: loading),
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  hint: 'you@university.ac.uk',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _password,
                  label: 'Password',
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: (v) => (v ?? '').isEmpty ? 'Enter your password' : null,
                  onSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push(RouteNames.forgotPassword),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 8),
                AppButton(label: 'Sign in', loading: loading, onPressed: _submit),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => context.go(RouteNames.accommodation),
                  child: const Text('Browse without an account'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
