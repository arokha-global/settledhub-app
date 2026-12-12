import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/config/env_config.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/features/auth/data/datasources/google_id_token_source.dart';
import 'package:settledhub_app/features/auth/domain/entities/user_entity.dart';
import 'package:settledhub_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:settledhub_app/features/auth/presentation/widgets/auth_widgets.dart';

import 'helpers/signed_out.dart';

class _MockRepo extends Mock implements AuthRepository {}

class _MockGoogle extends Mock implements GoogleIdTokenSource {}

void main() {
  late _MockRepo repo;
  late _MockGoogle google;
  const user = UserEntity(id: 'u1', email: 'asha@gmail.com', name: 'Asha Patel');

  setUp(() {
    repo = _MockRepo();
    google = _MockGoogle();
  });

  test('off by default: no client ID in a plain build', () {
    expect(EnvConfig.googleWebClientId, isEmpty);
    expect(EnvConfig.googleSignInEnabled, isFalse);
  });

  test('without the flag the picker refuses with the set-up message', () async {
    await expectLater(
      const GoogleIdTokenSource().pick(),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', GoogleIdTokenSource.notConfigured)),
    );
  });

  blocTest<AuthBloc, AuthState>(
    'a Google ID token signs in through the backend',
    build: () {
      when(() => google.pick()).thenAnswer((_) async => 'id-token');
      when(() => repo.googleSignIn(idToken: 'id-token')).thenAnswer((_) async => user);
      return AuthBloc(repo, google);
    },
    act: (b) => b.add(const AuthGoogleSignInRequested()),
    expect: () => [const AuthLoading(), const AuthAuthenticated(user)],
  );

  blocTest<AuthBloc, AuthState>(
    'closing the account picker goes back to signed out',
    build: () {
      when(() => google.pick()).thenAnswer((_) async => null);
      return AuthBloc(repo, google);
    },
    act: (b) => b.add(const AuthGoogleSignInRequested()),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
    verify: (_) => verifyNever(() => repo.googleSignIn(idToken: any(named: 'idToken'))),
  );

  blocTest<AuthBloc, AuthState>(
    'a backend refusal shows its message',
    build: () {
      when(() => google.pick()).thenAnswer((_) async => 'id-token');
      when(
        () => repo.googleSignIn(idToken: 'id-token'),
      ).thenThrow(ApiException('Your Google email is not verified', statusCode: 401));
      return AuthBloc(repo, google);
    },
    act: (b) => b.add(const AuthGoogleSignInRequested()),
    expect: () => [const AuthLoading(), const AuthError('Your Google email is not verified')],
  );

  for (final (code, status, message) in [
    ('INVALID_GOOGLE_TOKEN', 401, "We couldn't confirm your Google account. Please try again."),
    (
      'GOOGLE_EMAIL_UNVERIFIED',
      401,
      "Your Google account's email isn't verified yet. Verify it with Google, or sign in with your email instead.",
    ),
    ('GOOGLE_NOT_CONFIGURED', 503, "Google sign-in isn't available right now. Please sign in with your email or mobile."),
    ('GOOGLE_UNREACHABLE', 503, "We couldn't reach Google just now. Please try again in a moment."),
  ]) {
    blocTest<AuthBloc, AuthState>(
      '$code shows a friendly message',
      build: () {
        when(() => google.pick()).thenAnswer((_) async => 'id-token');
        when(
          () => repo.googleSignIn(idToken: 'id-token'),
        ).thenThrow(ApiException('backend text', statusCode: status, code: code));
        return AuthBloc(repo, google);
      },
      act: (b) => b.add(const AuthGoogleSignInRequested()),
      expect: () => [const AuthLoading(), AuthError(message)],
    );
  }

  testWidgets('the button shows only when enabled and starts the flow', (tester) async {
    await tester.pumpWidget(
      signedOutApp(const Scaffold(body: GoogleSignInSection(dividerText: 'Or sign in with email', loading: false))),
    );
    expect(find.text('Continue with Google'), findsNothing);

    final auth = MockAuthBloc();
    whenListen(auth, const Stream<AuthState>.empty(), initialState: const AuthUnauthenticated());
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: const MaterialApp(
          home: Scaffold(
            body: GoogleSignInSection(dividerText: 'Or sign in with email', loading: false, enabled: true),
          ),
        ),
      ),
    );
    expect(find.text('OR SIGN IN WITH EMAIL'), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    verify(() => auth.add(const AuthGoogleSignInRequested())).called(1);
  });
}
