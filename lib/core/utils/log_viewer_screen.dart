import 'package:flutter/material.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../routing/app_router.dart';
import '../../shared/widgets/game_bottom_nav.dart';
import 'app_logger.dart';

/// In-app Talker log viewer for testers (comprehensive on-device logger).
class LogViewerScreen extends StatelessWidget {
  const LogViewerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📊 Talker Logs'),
        centerTitle: true,
        elevation: 0,
      ),
      bottomNavigationBar: const GameBottomNav(currentRoute: AppRouter.logs),
      body: TalkerScreen(
        talker: AppLogger.talker,
        theme: TalkerScreenTheme(
          backgroundColor: Colors.black,
          textColor: Colors.white,
          logColors: {
            TalkerLogType.debug.key: const Color(0xFF6C63FF),
            TalkerLogType.info.key: const Color(0xFF00D4FF),
            TalkerLogType.warning.key: const Color(0xFFFF9500),
            TalkerLogType.error.key: const Color(0xFFFF3B30),
            TalkerLogType.critical.key: const Color(0xFFFF1744),
            TalkerLogType.verbose.key: const Color(0xFF9C9C9C),
            TalkerLogType.httpRequest.key: const Color(0xFFF602C1),
            TalkerLogType.httpResponse.key: const Color(0xFF4CAF50),
            TalkerLogType.httpError.key: const Color(0xFFFF3B30),
          },
        ),
      ),
    );
  }
}