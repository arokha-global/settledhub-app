import 'dart:async';

/// App-wide session signals (e.g. the refresh token was revoked), so the
/// network layer can ask the UI to log out without depending on it.
class SessionEvents {
  SessionEvents._();

  static final SessionEvents instance = SessionEvents._();

  final _expired = StreamController<void>.broadcast();

  Stream<void> get onExpired => _expired.stream;

  void expired() => _expired.add(null);
}
