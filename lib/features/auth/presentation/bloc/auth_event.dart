import 'package:equatable/equatable.dart';

import '../../domain/entities/user_entity.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// App start: restore a saved session.
final class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// The code flow (or sign-up) finished and stored a session for [user].
final class AuthSignedIn extends AuthEvent {
  const AuthSignedIn(this.user);
  final UserEntity user;

  @override
  List<Object?> get props => [user];
}

/// "Continue with Google" on the sign-in page.
final class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}

/// The account was deleted and its session cleared (see AuthRepository.deleteAccount).
final class AuthAccountDeleted extends AuthEvent {
  const AuthAccountDeleted();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Profile was edited; reload the account so headers and avatars update.
final class AuthUserRefreshRequested extends AuthEvent {
  const AuthUserRefreshRequested();
}

/// Raised by the network layer when the JWT has expired or was rejected.
final class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
