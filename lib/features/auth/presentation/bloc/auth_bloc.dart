import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/crash_reporting.dart';
import '../../../../core/session/session_events.dart';
import '../../data/datasources/google_id_token_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/logout_usecase.dart';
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
    on<AuthSignedIn>((event, emit) => emit(AuthAuthenticated(event.user)));
    on<AuthGoogleSignInRequested>(_onGoogle);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthAccountDeleted>((_, emit) => emit(const AuthUnauthenticated()));
    on<AuthUserRefreshRequested>(_onRefresh);
    on<AuthSessionExpired>((_, emit) {
      if (state is AuthAuthenticated) emit(const AuthUnauthenticated(sessionExpired: true));
    });
    _expiredSub = SessionEvents.instance.onExpired.listen((_) => add(const AuthSessionExpired()));
  }

  final AuthRepository _repository;
  final GoogleIdTokenSource _google;
  late final LogoutUseCase _logout = LogoutUseCase(_repository);
  late final StreamSubscription<void> _expiredSub;

  AuthRepository get repository => _repository;

  @override
  void onChange(Change<AuthState> change) {
    super.onChange(change);
    final next = change.nextState;
    if (next is AuthAuthenticated) {
      CrashReporting.setUser(next.user.id);
    } else if (next is AuthUnauthenticated) {
      CrashReporting.setUser(null);
    }
  }

  static String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> _onCheck(AuthCheckRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.restoreSession();
      emit(user == null ? const AuthUnauthenticated() : AuthAuthenticated(user));
    } catch (_) {
      emit(const AuthUnauthenticated());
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
      emit(AuthError(googleErrorMessage(e)));
    }
  }

  static String googleErrorMessage(Object e) => switch (e is ApiException ? e.code : null) {
    'INVALID_GOOGLE_TOKEN' => "We couldn't confirm your Google account. Please try again.",
    'GOOGLE_EMAIL_UNVERIFIED' =>
      "Your Google account's email isn't verified yet. Verify it with Google, or sign in with your email instead.",
    'GOOGLE_NOT_CONFIGURED' => "Google sign-in isn't available right now. Please sign in with your email or mobile.",
    'GOOGLE_UNREACHABLE' => "We couldn't reach Google just now. Please try again in a moment.",
    _ => _message(e),
  };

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
