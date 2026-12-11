import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/env_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/brand.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../bloc/auth_bloc.dart';

enum AuthTone { blue, green, red }

/// The website's auth layout on phones (src/app/(auth)/layout.tsx): logo and
/// "Back to home" on top, the form column, Privacy · Terms at the bottom.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.child,
    this.eyebrow,
    this.subtitle,
    this.icon,
    this.tone = AuthTone.blue,
    this.footer,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final IconData? icon;
  final AuthTone tone;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  const BrandLogo(height: 38),
                  const Spacer(),
                  TextButton(
                    onPressed: () => context.go(RouteNames.accommodation),
                    style: TextButton.styleFrom(foregroundColor: context.colors.textTertiary),
                    child: const Text('Back to home'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 432),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AuthHeader(eyebrow: eyebrow, title: title, description: subtitle, icon: icon, tone: tone),
                          child,
                          if (footer != null) ...[const SizedBox(height: 28), footer!],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => launchExternal(Uri.parse(AppConfig.privacyUrl)),
                    child: Text('Privacy Policy', style: muted),
                  ),
                  Text('·', style: muted),
                  TextButton(
                    onPressed: () => launchExternal(Uri.parse(AppConfig.termsUrl)),
                    child: Text('Terms of Service', style: muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon tile, eyebrow, serif title and description (website: AuthHeader).
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.description,
    this.icon,
    this.tone = AuthTone.blue,
  });

  final String title;
  final String? eyebrow;
  final String? description;
  final IconData? icon;
  final AuthTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final theme = Theme.of(context);
    final centered = icon != null;
    final (fg, bg) = switch (tone) {
      AuthTone.green => (c.success, c.mint),
      AuthTone.red => (c.error, c.errorLight),
      AuthTone.blue => (c.primary, c.primaryLight),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
              child: Icon(icon, size: 28, color: fg),
            ),
            const SizedBox(height: 22),
          ],
          if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: 10)],
          Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.headlineLarge,
              textAlign: centered ? TextAlign.center : TextAlign.start,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 10),
            Text(
              description!,
              style: theme.textTheme.bodyMedium?.copyWith(color: c.textTertiary, fontSize: 15),
              textAlign: centered ? TextAlign.center : TextAlign.start,
            ),
          ],
        ],
      ),
    );
  }
}

/// Small uppercase amber label above headings (website: Eyebrow).
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2.2, color: context.colors.warning),
  );
}

/// Full-width rounded primary action (website: marketing button, size lg).
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.loadingLabel,
  });

  final String label;
  final String? loadingLabel;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: loading ? null : onPressed,
    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
    child: loading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.onPrimary),
              ),
              if (loadingLabel != null) ...[const SizedBox(width: 10), Text(loadingLabel!)],
            ],
          )
        : Text(label),
  );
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

/// "Don't have an account? Sign up free" style row.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({super.key, required this.text, required this.action, required this.onTap});

  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.textTertiary)),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    );
  }
}

/// "Or sign in with email" divider (website: AuthDivider).
class AuthDivider extends StatelessWidget {
  const AuthDivider(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 22),
    child: Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: context.colors.textTertiary,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    ),
  );
}

/// Website's "Continue with Google" button and divider.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: loading ? null : () => context.read<AuthBloc>().add(const AuthGoogleSignInRequested()),
          icon: const Text(
            'G',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF4285F4)),
          ),
          label: const Text('Continue with Google'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            shape: const StadiumBorder(),
            side: BorderSide(color: context.colors.border, width: 1.5),
            foregroundColor: context.colors.textPrimary,
          ),
        ),
        AuthDivider(dividerText),
      ],
    );
  }
}

/// Password strength bar under the sign-up password (website: getPasswordStrength).
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password});

  final String password;

  static (int, String) score(String p) {
    var s = 0;
    if (p.length >= 8) s++;
    if (p.length >= 12) s++;
    if (RegExp('[a-z]').hasMatch(p) && RegExp('[A-Z]').hasMatch(p)) s++;
    if (RegExp(r'\d').hasMatch(p)) s++;
    if (RegExp('[^a-zA-Z0-9]').hasMatch(p)) s++;
    return switch (s) {
      <= 1 => (1, 'Weak'),
      2 => (2, 'Fair'),
      3 => (3, 'Good'),
      4 => (4, 'Strong'),
      _ => (5, 'Very strong'),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final (level, label) = score(password);
    final color = switch (level) {
      1 => c.error,
      2 || 3 => c.warning,
      _ => c.primary,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: i < 5 ? 4 : 0),
                    decoration: BoxDecoration(
                      color: i <= level ? color : c.surfaceMuted,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              text: 'Password strength: ',
              children: [
                TextSpan(
                  text: label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            style: TextStyle(fontSize: 12, color: c.textTertiary),
          ),
        ],
      ),
    );
  }
}
