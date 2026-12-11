import '../entities/user_entity.dart';

/// Email + password auth against backend-settledhub (auth.controller.ts).
abstract class AuthRepository {
  /// Signs in and stores the session. Throws ApiException with the backend
  /// message (e.g. "Please verify your email address").
  Future<UserEntity> login({required String email, required String password});

  /// Signs in with a Google ID token (POST /auth/google/mobile) and stores the session.
  Future<UserEntity> googleSignIn({required String idToken});

  /// Creates the account; the backend emails a verification link.
  /// Returns the backend's message.
  Future<String> register({
    required String name,
    required String email,
    required String password,
    String? university,
  });

  Future<void> resendVerification({required String email});

  Future<void> forgotPassword({required String email});

  /// The stored account, or null when signed out / the session has expired.
  Future<UserEntity?> restoreSession();

  /// Fresh copy of the account from the server (and caches it).
  Future<UserEntity> refreshUser();

  Future<void> logout();
}
