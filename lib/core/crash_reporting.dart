import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Sends crashes and uncaught errors to Firebase Crashlytics (project settledhub-517420).
/// Android only for now: iOS has no GoogleService-Info.plist yet. Debug builds report nothing.
class CrashReporting {
  CrashReporting._();

  static bool _enabled = false;

  static bool get enabled => _enabled;

  static Future<void> init() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      final crashlytics = FirebaseCrashlytics.instance;
      await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
      FlutterError.onError = crashlytics.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        crashlytics.recordError(error, stack, fatal: true);
        return true;
      };
      _enabled = true;
    } catch (e) {
      debugPrint('Crash reporting off: $e');
    }
  }

  /// Tags reports with the signed-in account (its id only, never email or name).
  static Future<void> setUser(String? userId) async {
    if (!_enabled) return;
    await FirebaseCrashlytics.instance.setUserIdentifier(userId ?? '');
  }
}
