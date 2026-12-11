import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/brand.dart';
import '../bloc/auth_bloc.dart';

/// Shared layout for sign-in / sign-up / reset screens: logo, title, form card.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? footer;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: showBack ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandLogo(height: 48)),
                    const SizedBox(height: 28),
                    Text(title, style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    Text(subtitle, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 28),
                    child,
                    if (footer != null) ...[const SizedBox(height: 24), footer!],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Red/amber/green inline banner for form-level messages.
class FormBanner extends StatelessWidget {
  const FormBanner({super.key, required this.message, this.kind = BannerKind.error, this.action});

  final String message;
  final BannerKind kind;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (kind) {
      BannerKind.error => (context.colors.errorLight, context.colors.error, Icons.error_outline),
      BannerKind.warning => (context.colors.warningLight, context.colors.warning, Icons.mark_email_unread_outlined),
      BannerKind.success => (context.colors.successLight, context.colors.success, Icons.check_circle_outline),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                ),
                ?action,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum BannerKind { error, warning, success }

/// "Don't have an account? Sign up" style row.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({super.key, required this.text, required this.action, required this.onTap});

  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    );
  }
}

/// Website's "Continue with Google" button and "Or … with email" divider.
/// Renders nothing unless EnvConfig.googleSignInEnabled.
class GoogleSignInSection extends StatelessWidget {
  const GoogleSignInSection({super.key, required this.dividerText, required this.loading, this.enabled});

  final String dividerText;
  final bool loading;

  /// Overrides the build flag (tests).
  final bool? enabled;

  @override
  Widget build(BuildContext context) {
    if (!(enabled ?? EnvConfig.googleSignInEnabled)) return const SizedBox.shrink();
    final muted = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: loading ? null : () => context.read<AuthBloc>().add(const AuthGoogleSignInRequested()),
          icon: const Text(
            'G',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: Color(0xFF4285F4)),
          ),
          label: const Text('Continue with Google'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(dividerText, style: muted),
              ),
              const Expanded(child: Divider()),
            ],
          ),
        ),
      ],
    );
  }
}
