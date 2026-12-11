import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_widgets.dart';

/// Sends the reset link (website: /forgot-password). The link opens the
/// website's reset form; the new password then works here too.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthBloc>().repository.forgotPassword(email: _email.text.trim());
      _sent = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return AuthScaffold(
        icon: Icons.mail_outline,
        title: 'Check your email',
        subtitle:
            'If an account exists for ${_email.text.trim()}, we\'ve sent a password reset link. '
            'Please check your inbox and spam folder.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthPrimaryButton(label: 'Back to Sign In', onPressed: () => context.go(RouteNames.signIn)),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
              onPressed: () => setState(() => _sent = false),
              child: const Text('Try a different email'),
            ),
          ],
        ),
      );
    }
    return AuthScaffold(
      eyebrow: 'Account recovery',
      title: AppStrings.forgotTitle,
      subtitle: AppStrings.forgotBody,
      footer: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => context.go(RouteNames.signIn),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Back to sign in'),
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) FormBanner(message: _error!),
            AppTextField(
              controller: _email,
              label: 'Email address',
              hint: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            AuthPrimaryButton(
              label: 'Send Reset Link',
              loadingLabel: 'Sending...',
              loading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
