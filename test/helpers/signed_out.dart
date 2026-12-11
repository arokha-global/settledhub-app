import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

/// [child] in a themed app with a signed-out [AuthBloc] (for pages with a save button).
Widget signedOutApp(Widget child) {
  final auth = MockAuthBloc();
  whenListen(auth, const Stream<AuthState>.empty(), initialState: const AuthUnauthenticated());
  return BlocProvider<AuthBloc>.value(
    value: auth,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}
