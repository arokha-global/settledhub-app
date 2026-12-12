import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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
    'a finished code sign-in marks the user signed in',
    build: () => AuthBloc(repo),
    act: (b) => b.add(const AuthSignedIn(user)),
    expect: () => [const AuthAuthenticated(user)],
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
