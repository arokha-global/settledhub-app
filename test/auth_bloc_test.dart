import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/features/auth/domain/entities/user_entity.dart';
import 'package:settledhub_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:settledhub_app/features/auth/presentation/bloc/auth_bloc.dart';

class _MockRepo extends Mock implements AuthRepository {}

void main() {
  late _MockRepo repo;
  const user = UserEntity(id: 'u1', email: 'asha@uni.ac.uk', name: 'Asha Patel');

  setUp(() => repo = _MockRepo());

  blocTest<AuthBloc, AuthState>(
    'restores a saved session',
    build: () {
      when(() => repo.restoreSession()).thenAnswer((_) async => user);
      return AuthBloc(repo);
    },
    act: (b) => b.add(const AuthCheckRequested()),
    expect: () => [const AuthLoading(), const AuthAuthenticated(user)],
  );

  blocTest<AuthBloc, AuthState>(
    'no saved session -> unauthenticated',
    build: () {
      when(() => repo.restoreSession()).thenAnswer((_) async => null);
      return AuthBloc(repo);
    },
    act: (b) => b.add(const AuthCheckRequested()),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
  );

  blocTest<AuthBloc, AuthState>(
    'login success',
    build: () {
      when(() => repo.login(email: 'asha@uni.ac.uk', password: 'password1')).thenAnswer((_) async => user);
      return AuthBloc(repo);
    },
    act: (b) => b.add(const AuthLoginRequested(email: ' asha@uni.ac.uk ', password: 'password1')),
    expect: () => [const AuthLoading(), const AuthAuthenticated(user)],
  );

  blocTest<AuthBloc, AuthState>(
    'unverified email is flagged so the screen can offer a resend',
    build: () {
      when(() => repo.login(email: any(named: 'email'), password: any(named: 'password')))
          .thenThrow(ApiException('Please verify your email address', statusCode: 401));
      return AuthBloc(repo);
    },
    act: (b) => b.add(const AuthLoginRequested(email: 'asha@uni.ac.uk', password: 'password1')),
    expect: () => [
      const AuthLoading(),
      const AuthError('Please verify your email address', needsVerification: true, email: 'asha@uni.ac.uk'),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'sign-up leads to the verify-email step',
    build: () {
      when(() => repo.register(
            name: 'Asha Patel',
            email: 'asha@uni.ac.uk',
            password: 'password1',
            university: null,
          )).thenAnswer((_) async => 'Account created. Please verify your email.');
      return AuthBloc(repo);
    },
    act: (b) => b.add(const AuthRegisterRequested(
      name: 'Asha Patel',
      email: 'asha@uni.ac.uk',
      password: 'password1',
      university: '  ',
    )),
    expect: () => [
      const AuthLoading(),
      const AuthVerificationSent(email: 'asha@uni.ac.uk', message: 'Account created. Please verify your email.'),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'expired session signs the user out with a reason',
    build: () {
      when(() => repo.restoreSession()).thenAnswer((_) async => user);
      return AuthBloc(repo);
    },
    seed: () => const AuthAuthenticated(user),
    act: (b) => b.add(const AuthSessionExpired()),
    expect: () => [const AuthUnauthenticated(sessionExpired: true)],
  );

  blocTest<AuthBloc, AuthState>(
    'logout',
    build: () {
      when(() => repo.logout()).thenAnswer((_) async {});
      return AuthBloc(repo);
    },
    seed: () => const AuthAuthenticated(user),
    act: (b) => b.add(const AuthLogoutRequested()),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
    verify: (_) => verify(() => repo.logout()).called(1),
  );
}
