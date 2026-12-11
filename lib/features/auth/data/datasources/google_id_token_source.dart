import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/network/api_client.dart';

/// Shows Google's account picker and returns the ID token, or null if the user closes it.
class GoogleIdTokenSource {
  const GoogleIdTokenSource();

  static const notConfigured = 'Google Sign-In is not set up in this build. Please sign in with email.';
  static const noIdToken = 'Google Sign-In failed: No ID token received';
  static const failed = 'Google Sign-In failed. Please try again.';

  Future<String?> pick() async {
    if (!EnvConfig.googleSignInEnabled) throw ApiException(notConfigured);
    final google = GoogleSignIn(
      scopes: const ['email', 'profile'],
      clientId: EnvConfig.googleIosClientId.isEmpty ? null : EnvConfig.googleIosClientId,
      serverClientId: EnvConfig.googleWebClientId,
    );
    try {
      await google.signOut();
      final account = await google.signIn();
      if (account == null) return null;
      final token = (await account.authentication).idToken;
      if (token == null) throw ApiException(noIdToken);
      return token;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(failed);
    }
  }
}
