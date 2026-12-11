import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/theme_cubit.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../l10n/gen/app_localizations.dart';
import 'routes/app_router.dart';
import 'routes/route_names.dart';

class App extends StatefulWidget {
  const App({super.key, this.authBloc, this.themeCubit});

  /// Injected in tests; created here otherwise.
  final AuthBloc? authBloc;
  final ThemeCubit? themeCubit;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthBloc _auth = widget.authBloc ?? AuthBloc();
  late final ThemeCubit _theme = widget.themeCubit ?? (ThemeCubit()..load());
  late final GoRouter _router = createRouter(_auth);

  @override
  void initState() {
    super.initState();
    // Restore the saved session before any screen (including a deep link) loads data.
    if (_auth.state is AuthInitial) _auth.add(const AuthCheckRequested());
  }

  @override
  void dispose() {
    _router.dispose();
    if (widget.authBloc == null) _auth.close();
    if (widget.themeCubit == null) _theme.close();
    super.dispose();
  }

  void _onAuthChanged(BuildContext context, AuthState state) {
    // Signed out from a signed-in screen (button or expired session): the
    // router redirect handles protected screens; land on browse otherwise.
    if (state is AuthUnauthenticated) {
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
        BlocProvider(create: (_) => DashboardCubit()),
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
          builder: (context, child) =>
              BlocListener<AuthBloc, AuthState>(listener: _onAuthChanged, child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}
