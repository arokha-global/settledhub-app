import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/brand.dart';
import '../bloc/auth_bloc.dart';

/// Restores the saved session, then opens the app. Browsing works signed out,
/// so both outcomes land on accommodation; signed-in users go to the dashboard.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    // App.initState already asked AuthBloc to restore the session.
    final bloc = context.read<AuthBloc>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _route(bloc.state));
  }

  void _route(AuthState state) {
    if (!mounted) return;
    if (state is AuthAuthenticated) context.go(RouteNames.dashboard);
    if (state is AuthUnauthenticated) context.go(RouteNames.accommodation);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) => _route(state),
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogo(height: 64),
              const SizedBox(height: 16),
              Text(AppStrings.tagline, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 32),
              const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6)),
            ],
          ),
        ),
      ),
    );
  }
}
