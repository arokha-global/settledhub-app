import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_strings.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_widgets.dart';

/// Shown after sign-up. The verification link opens the website, which
/// verifies the account; the user then signs in here.
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key, required this.email});

  final String email;

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  bool _sending = false;
  String? _result;
  bool _ok = true;

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      await context.read<AuthBloc>().repository.resendVerification(email: widget.email);
      _ok = true;
      _result = 'If an account exists, a new verification email has been sent.';
    } catch (e) {
      _ok = false;
      _result = e.toString();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      icon: Icons.mail_outline,
      title: AppStrings.verifyEmailTitle,
      subtitle: widget.email.isEmpty
          ? AppStrings.verifyEmailBody
          : "We've sent a verification link to ${widget.email}. Click the link to verify your account.",
      footer: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => context.go(RouteNames.signIn),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Back to sign in'),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_result != null) FormBanner(message: _result!, kind: _ok ? BannerKind.success : BannerKind.error),
          AuthPrimaryButton(label: 'Continue to Sign In', onPressed: () => context.go(RouteNames.signIn)),
          if (widget.email.isNotEmpty) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
              onPressed: _sending ? null : _resend,
              child: Text(_sending ? 'Sending...' : 'Resend verification email'),
            ),
          ],
        ],
      ),
    );
  }
}
