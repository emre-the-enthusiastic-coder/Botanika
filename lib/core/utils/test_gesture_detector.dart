import 'package:flutter/material.dart';
import '../routing/app_router.dart';
import 'app_logger.dart';

/// Hidden test gesture detector for accessing TalkerScreen/dev tools.
/// 
/// Usage: Wrap any widget with TestGestureDetector to enable:
/// - Long-press (2+ seconds) anywhere on screen to open logs
/// - Tap top-right corner 5 times to open logs
class TestGestureDetector extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTestGetureTrigger;

  const TestGestureDetector({
    required this.child,
    this.onTestGetureTrigger,
    super.key,
  });

  @override
  State<TestGestureDetector> createState() => _TestGestureDetectorState();
}

class _TestGestureDetectorState extends State<TestGestureDetector> {
  int _tapCount = 0;
  DateTime? _lastTapTime;
  static const _topRightTapAreaSize = 80.0; // 80x80 area at top-right

  void _onTopRightTap(TapUpDetails details) {
    final now = DateTime.now();
    
    // Reset if more than 2 seconds since last tap
    if (_lastTapTime != null && 
        now.difference(_lastTapTime!).inSeconds > 2) {
      _tapCount = 0;
    }

    _lastTapTime = now;
    _tapCount++;

    AppLogger.debug('TEST: Tap #$_tapCount in top-right corner');

    if (_tapCount >= 5) {
      _tapCount = 0;
      _triggerTestMode('5-tap detected');
    }
  }

  void _onLongPress() {
    _triggerTestMode('Long-press detected');
  }

  void _triggerTestMode(String triggerMethod) {
    AppLogger.info('🧪 TEST MODE ACTIVATED via $triggerMethod');
    
    widget.onTestGetureTrigger?.call();
    
    // Show brief feedback
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🧪 Opening Talker Logs...'),
          duration: Duration(milliseconds: 500),
          backgroundColor: Colors.purple,
        ),
      );
      
      // Navigate to logs route
      Navigator.of(context).pushNamed(AppRouter.logs);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: _onLongPress,
      onTapUp: (details) {
        // Check if tap is in top-right corner (80x80 area)
        final isTopRight = details.globalPosition.dx > 
            (MediaQuery.of(context).size.width - _topRightTapAreaSize) &&
            details.globalPosition.dy < _topRightTapAreaSize;
        
        if (isTopRight) {
          _onTopRightTap(details);
        }
      },
      child: Stack(
        children: [
          widget.child,
          // Invisible tap target overlay in top-right (for visual feedback during development)
          Positioned(
            top: 0,
            right: 0,
            width: _topRightTapAreaSize,
            height: _topRightTapAreaSize,
            child: Material(
              color: Colors.transparent,
              child: Tooltip(
                message: 'Tap 5× for logs or long-press anywhere',
                child: Container(
                  // Invisible container for tap detection
                  color: Colors.transparent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
