import 'package:flutter/foundation.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:talker/talker.dart';

/// App-wide logger backed by Talker — comprehensive on-device logging.
class AppLogger {
  AppLogger._();

  static late final Talker _talker;

  static Talker get talker => _talker;

  /// Initialize Talker with full-powered on-device logging.
  static void init() {
    _talker = Talker(
      settings: TalkerSettings(
        useConsoleLogs: true,
        useHistory: true,
        enabled: true,
        maxHistoryItems: 10000,
      ),
    );
    
    info('🌱 Talker initialized — Full on-device logging enabled');
  }

  static void debug(String message) {
    _talker.debug(message);
  }

  static void info(String message) {
    _talker.info('ℹ️ $message');
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    _talker.error('❌ $message', error, stackTrace);
    if (_supportsCrashlyticsPlatform && error != null) {
      FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        reason: message,
      );
    }
  }

  static void success(String message) {
    _talker.info('✅ $message');
  }

  static void warning(String message) {
    _talker.warning('⚠️ $message');
  }

  static void critical(String message, [Object? error, StackTrace? stackTrace]) {
    _talker.critical('🔥 $message', error, stackTrace);
    if (_supportsCrashlyticsPlatform && error != null) {
      FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        reason: message,
        fatal: true,
      );
    }
  }

  static bool get _supportsCrashlyticsPlatform {
    if (kIsWeb) {
      return false;
    }

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }
}
