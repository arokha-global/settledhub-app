import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/theme_cubit.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/messages/presentation/cubit/messages_cubits.dart';
import '../features/platform_settings/presentation/availability_pages.dart';
import '../features/platform_settings/presentation/public_settings_cubit.dart';
import '../l10n/gen/app_localizations.dart';
import 'routes/app_router.dart';
import 'routes/route_names.dart';

class App extends StatefulWidget {
  const App({super.key, this.authBloc, this.themeCubit, this.settingsCubit});

  /// Injected in tests; created here otherwise.
  final AuthBloc? authBloc;
  final ThemeCubit? themeCubit;
  final PublicSettingsCubit? settingsCubit;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final AuthBloc _auth = widget.authBloc ?? AuthBloc();
  late final ThemeCubit _theme = widget.themeCubit ?? (ThemeCubit()..load());
  late final PublicSettingsCubit _settings = widget.settingsCubit ?? (PublicSettingsCubit()..load());
  late final GoRouter _router = createRouter(_auth, _settings);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Restore the saved session before any screen (including a deep link) loads data.
    if (_auth.state is AuthInitial) _auth.add(const AuthCheckRequested());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _settings.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    if (widget.authBloc == null) _auth.close();
    if (widget.themeCubit == null) _theme.close();
    if (widget.settingsCubit == null) _settings.close();
    super.dispose();
  }

  void _onAuthChanged(BuildContext context, AuthState state) {
    // Signed out from a signed-in screen (button or expired session): the
    // router redirect handles protected screens; land on browse otherwise.
    if (state is AuthUnauthenticated) {
      DashboardPage.onboardingChecked = false;
      context.read<UnreadMessagesCubit>().clear();
      context.read<DashboardCubit>().reset();
      final path = _router.routerDelegate.currentConfiguration.uri.path;
      if (!RouteNames.isPublicPath(path)) _router.go(RouteNames.signIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _auth),
        BlocProvider.value(value: _theme),
        BlocProvider.value(value: _settings),
        BlocProvider(create: (_) => DashboardCubit()),
        BlocProvider(create: (_) => UnreadMessagesCubit()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, mode) => MaterialApp.router(
          title: 'SettledHub',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          routerConfig: _router,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => BlocListener<AuthBloc, AuthState>(
            listener: _onAuthChanged,
            child: _MaintenanceGate(
              onRetry: _settings.load,
              onStaffSignIn: () => _router.go(RouteNames.signIn),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Maintenance mode hides the app from everyone but admins, as on the website,
/// whose notice links staff to the sign-in page.
class _MaintenanceGate extends StatefulWidget {
  const _MaintenanceGate({required this.onRetry, required this.onStaffSignIn, required this.child});

  final VoidCallback onRetry;
  final VoidCallback onStaffSignIn;
  final Widget child;

  @override
  State<_MaintenanceGate> createState() => _MaintenanceGateState();
}

class _MaintenanceGateState extends State<_MaintenanceGate> {
  bool _staffSigningIn = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<PublicSettingsCubit>().state;
    final auth = context.watch<AuthBloc>().state;
    final signedIn = auth is AuthAuthenticated;
    final isAdmin = signedIn && auth.user.isAdmin;
    if (!settings.maintenanceEnabled || isAdmin || (_staffSigningIn && !signedIn)) return widget.child;
    return MaintenancePage(
      message: settings.maintenanceMessage,
      onRetry: widget.onRetry,
      onStaffSignIn: signedIn
          ? null
          : () {
              setState(() => _staffSigningIn = true);
              widget.onStaffSignIn();
            },
    );
  }
}
