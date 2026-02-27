import 'package:flutter_dotenv/flutter_dotenv.dart';

/// App-wide string and numeric constants.
class AppConstants {
  AppConstants._();

  // ── App Info ──────────────────────────────────────────────
  static const String appName = 'Botanika';
  static const String appVersion = '1.0.0';

  // ── Plant.id API ──────────────────────────────────────────
  static const String plantIdBaseUrl = 'https://api.plant.id/v3';
  static String get plantIdProxyUrl => dotenv.env['PLANT_ID_PROXY_URL'] ?? '';

  // ── Meshy.ai API (Image-to-3D) ────────────────────────────
  static const String meshyApiBaseUrl = 'https://api.meshy.ai/openapi/v1';
  static String get meshyApiKey =>
      dotenv.env['MESHY_API_KEY'] ?? '';

  // ── Image Compression ─────────────────────────────────────
  static const int maxImageSizeKB = 300;

  // ── Water Levels ──────────────────────────────────────────
  static const int waterLevelMax = 100;
  static const int waterLevelMin = 0;
  static const int waterPerTap = 20;

  // ── 3D Model Paths ────────────────────────────────────────
  static const String fallbackModel = 'assets/models/fallback.glb';
  static final Map<String, String> speciesModelMap = {
    'cactus': 'assets/models/cactus.glb',
    'sunflower': 'assets/models/sunflower.glb',
    'rose': 'assets/models/rose.glb',
    'tomato': 'assets/models/tomato.glb',
  };
}
