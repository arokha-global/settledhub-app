import '../../../../core/network/api_client.dart';
import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/login_code_models.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl([AuthRemoteDataSource? remote, SecureStorage? storage])
      : _remote = remote ?? AuthRemoteDataSource(),
        _storage = storage ?? SecureStorage();

  final AuthRemoteDataSource _remote;
  final SecureStorage _storage;

  @override
  Future<LoginCodeChallenge> requestLoginCode({required String identifier, String? countryCode}) =>
      _remote.requestLoginCode(identifier: identifier, countryCode: countryCode);

  @override
  Future<LoginCodeResult> verifyLoginCode({required String requestId, required String code}) async {
    final res = await _remote.verifyLoginCode(requestId: requestId, code: code);
    if (res.signup != null) return LoginCodeResult.newAccount(res.signup!);
    return LoginCodeResult.signedIn(await _persist(res.tokens!));
  }

  @override
  Future<UserEntity> completeSignup(SignupDetails details) async => _persist(await _remote.completeSignup(details));

  @override
  Future<UserEntity> googleSignIn({required String idToken}) async => _persist(await _remote.googleSignIn(idToken));

  Future<UserEntity> _persist(LoginTokens tokens) async {
    await _storage.clearSession();
    await _storage.setAccessToken(tokens.sessionToken);
    if (tokens.csrfToken != null) await _storage.setCsrfToken(tokens.csrfToken!);
    try {
      return await refreshUser();
    } catch (_) {
      await _storage.clearSession();
      rethrow;
    }
  }

  @override
  Future<UserEntity?> restoreSession() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty || AuthInterceptor.isExpired(token)) {
      await _storage.clearSession();
      return null;
    }
    final cached = await _storage.getProfile();
    if (cached != null) return UserModel.fromJson(cached);
    try {
      return await refreshUser();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserEntity> refreshUser() async {
    final json = await _remote.me();
    if (json == null) throw ApiException('Please sign in again.', statusCode: 401);
    final user = UserModel.fromJson(json);
    await _storage.setProfile(user.toJson());
    return user;
  }

  @override
  Future<void> deleteAccount() async {
    await _remote.deleteAccount();
    await _storage.clearSession();
  }

  @override
  Future<void> logout() async {
    try {
      await _remote.signout();
    } catch (_) {
      // Signing out locally is what matters; the JWT simply stops being sent.
    }
    await _storage.clearSession();
  }
}
