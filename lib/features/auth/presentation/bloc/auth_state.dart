import 'package:equatable/equatable.dart';

import '../../domain/entities/user_entity.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final UserEntity user;

  @override
  List<Object?> get props => [user];
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.sessionExpired = false});

  /// True when the user was signed out by the server, so the UI can say why.
  final bool sessionExpired;

  @override
  List<Object?> get props => [sessionExpired];
}

final class AuthError extends AuthState {
  const AuthError(this.message, {this.needsVerification = false, this.email});
  final String message;

  /// Sign-in was refused because the email is not verified yet.
  final bool needsVerification;
  final String? email;

  @override
  List<Object?> get props => [message, needsVerification, email];
}

/// Account created; the user must click the link emailed to [email].
final class AuthVerificationSent extends AuthState {
  const AuthVerificationSent({required this.email, required this.message});
  final String email;
  final String message;

  @override
  List<Object?> get props => [email, message];
}
