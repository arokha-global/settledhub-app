import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/app_button.dart';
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
      _result = 'Sent again. Check your inbox and spam folder.';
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
      title: AppStrings.verifyEmailTitle,
      subtitle: AppStrings.verifyEmailBody.replaceFirst('{email}', widget.email.isEmpty ? 'your email' : widget.email),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.mark_email_read_outlined, size: 64),
          const SizedBox(height: 24),
          if (_result != null)
            FormBanner(message: _result!, kind: _ok ? BannerKind.success : BannerKind.error),
          AppButton(label: 'I have verified, sign in', onPressed: () => context.go(RouteNames.signIn)),
          const SizedBox(height: 12),
          if (widget.email.isNotEmpty)
            AppButton(
              label: 'Resend email',
              outlined: true,
              loading: _sending,
              onPressed: _resend,
            ),
        ],
      ),
    );
  }
}
