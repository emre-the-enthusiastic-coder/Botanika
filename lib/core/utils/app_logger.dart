import 'dart:developer' as developer;

/// Lightweight logger for dev builds.
class AppLogger {
  AppLogger._();

  static void info(String message) {
    developer.log('ℹ️ $message', name: 'Botanika');
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log('❌ $message', name: 'Botanika', error: error, stackTrace: stackTrace);
  }

  static void success(String message) {
    developer.log('✅ $message', name: 'Botanika');
  }
}
