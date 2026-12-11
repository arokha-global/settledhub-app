import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// App start: restore a saved session.
final class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});
  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// "Continue with Google" on the sign-in or sign-up page.
final class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}

final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.name,
    required this.email,
    required this.password,
    this.university,
  });
  final String name;
  final String email;
  final String password;
  final String? university;

  @override
  List<Object?> get props => [name, email, password, university];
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
