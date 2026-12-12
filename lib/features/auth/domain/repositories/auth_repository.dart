import '../../data/models/login_code_models.dart';
import '../entities/user_entity.dart';

/// Passwordless auth against backend-settledhub: a code by email or WhatsApp, or Google.
abstract class AuthRepository {
  /// Sends a 6-digit code to an email address or (on WhatsApp) a mobile number.
  Future<LoginCodeChallenge> requestLoginCode({required String identifier, String? countryCode});

  /// Checks the code. Existing accounts are signed in and the session stored.
  Future<LoginCodeResult> verifyLoginCode({required String requestId, required String code});

  /// Creates the account for a verified new identifier and stores the session.
  Future<UserEntity> completeSignup(SignupDetails details);

  /// Signs in with a Google ID token (POST /auth/google/mobile) and stores the session.
  Future<UserEntity> googleSignIn({required String idToken});

  /// The stored account, or null when signed out / the session has expired.
  Future<UserEntity?> restoreSession();

  /// Fresh copy of the account from the server (and caches it).
  Future<UserEntity> refreshUser();

  Future<void> logout();

  /// Permanently deletes the account and its listings, then clears the stored session.
  Future<void> deleteAccount();
}
