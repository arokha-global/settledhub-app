import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/session/session_events.dart';
import '../../data/datasources/google_id_token_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

export 'auth_event.dart';
export 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc([AuthRepository? repository, GoogleIdTokenSource? google])
      : _repository = repository ?? AuthRepositoryImpl(),
        _google = google ?? const GoogleIdTokenSource(),
        super(const AuthInitial()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginRequested>(_onLogin);
    on<AuthGoogleSignInRequested>(_onGoogle);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthUserRefreshRequested>(_onRefresh);
    on<AuthSessionExpired>((_, emit) {
      if (state is AuthAuthenticated) emit(const AuthUnauthenticated(sessionExpired: true));
    });
    _expiredSub = SessionEvents.instance.onExpired.listen((_) => add(const AuthSessionExpired()));
  }

  final AuthRepository _repository;
  final GoogleIdTokenSource _google;
  late final LoginUseCase _login = LoginUseCase(_repository);
  late final RegisterUseCase _register = RegisterUseCase(_repository);
  late final LogoutUseCase _logout = LogoutUseCase(_repository);
  late final StreamSubscription<void> _expiredSub;

  AuthRepository get repository => _repository;

  static String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  static bool isUnverified(String message) => message.toLowerCase().contains('verify your email');

  Future<void> _onCheck(AuthCheckRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.restoreSession();
      emit(user == null ? const AuthUnauthenticated() : AuthAuthenticated(user));
    } catch (_) {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onLogin(AuthLoginRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      emit(AuthAuthenticated(await _login(email: event.email, password: event.password)));
    } catch (e) {
      final msg = _message(e);
      emit(AuthError(msg, needsVerification: isUnverified(msg), email: event.email.trim()));
    }
  }

  Future<void> _onGoogle(AuthGoogleSignInRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      final idToken = await _google.pick();
      if (idToken == null) {
        emit(const AuthUnauthenticated());
        return;
      }
      emit(AuthAuthenticated(await _repository.googleSignIn(idToken: idToken)));
    } catch (e) {
      emit(AuthError(_message(e)));
    }
  }

  Future<void> _onRegister(AuthRegisterRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      final message = await _register(
        name: event.name,
        email: event.email,
        password: event.password,
        university: event.university,
      );
      emit(AuthVerificationSent(email: event.email.trim(), message: message));
    } catch (e) {
      emit(AuthError(_message(e)));
    }
  }

  Future<void> _onLogout(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    await _logout();
    emit(const AuthUnauthenticated());
  }

  Future<void> _onRefresh(AuthUserRefreshRequested event, Emitter<AuthState> emit) async {
    if (state is! AuthAuthenticated) return;
    try {
      emit(AuthAuthenticated(await _repository.refreshUser()));
    } catch (_) {
      // Keep the current user; a 401 is handled by AuthSessionExpired.
    }
  }

  @override
  Future<void> close() {
    _expiredSub.cancel();
    return super.close();
  }
}
