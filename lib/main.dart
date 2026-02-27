import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/api_client.dart';
import 'core/utils/app_logger.dart';
import 'firebase_options.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    await dotenv.load(fileName: '.env');

    // Initialize Firebase (Auth + Firestore + Storage + Crashlytics)
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    AppLogger.init();
    ApiClient.init();

    if (_supportsCrashlyticsPlatform) {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
    }

    AppLogger.info('Botanika initialized — Firebase full-stack ready');

    runApp(
      const ProviderScope(
        child: BotanikaApp(),
      ),
    );
  }, (error, stackTrace) {
    if (_supportsCrashlyticsPlatform) {
      FirebaseCrashlytics.instance.recordError(error, stackTrace, fatal: true);
    }
    AppLogger.error('Zone error caught', error, stackTrace);
  });
}

bool get _supportsCrashlyticsPlatform {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

class BotanikaApp extends StatelessWidget {
  const BotanikaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Botanika',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      navigatorObservers: [],
      onGenerateRoute: AppRouter.onGenerateRoute,
      initialRoute: AppRouter.login,
    );
  }
}
