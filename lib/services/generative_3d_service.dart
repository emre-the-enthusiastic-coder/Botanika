import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/constants/app_constants.dart';
import '../core/models/plant_archetype.dart';
import '../core/utils/api_client.dart';
import '../core/utils/app_logger.dart';

/// Status of a Meshy.ai 3D generation task.
enum GenerationStatus {
  pending,
  inProgress,
  succeeded,
  failed,
  noApiKey,
}

/// Result of polling a generation task.
class GenerationResult {
  final GenerationStatus status;
  final String? glbUrl;
  final int? progress; // 0-100
  final String? errorMessage;

  const GenerationResult({
    required this.status,
    this.glbUrl,
    this.progress,
    this.errorMessage,
  });
}

/// Service for generating custom 3D plant models from images.
///
/// Integrates with Meshy.ai Image-to-3D API:
/// - POST /image-to-3d  → creates a generation task
/// - GET  /image-to-3d/{id} → polls for completion
///
/// Falls back to archetype base models when generation is unavailable.
class Generative3DService {
  Generative3DService._();

  // ── Task Creation ─────────────────────────────────────────

  /// Submit a plant photo for 3D model generation.
  ///
  /// [imageUrl] must be a publicly accessible URL.
  /// Returns a task ID string for polling, or null on failure.
  static Future<String?> createImageTo3DTask(String imageUrl) async {
    final apiKey = AppConstants.meshyApiKey;
    if (apiKey.isEmpty) {
      AppLogger.info(
        'Generative3D: No MESHY_API_KEY configured — skipping generation',
      );
      return null;
    }

    try {
      final response = await ApiClient.instance.post(
        '${AppConstants.meshyApiBaseUrl}/image-to-3d',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
        ),
        data: {
          'image_url': imageUrl,
          'should_texture': true,
          'ai_model': 'meshy-5',
          'topology': 'quad',
          'target_polycount': 30000,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 202) {
        final dynamic responseData = response.data;
        final data = responseData is Map<String, dynamic>
            ? responseData
            : jsonDecode(responseData as String) as Map<String, dynamic>;
        final taskId = data['result'] as String?;
        AppLogger.success('Generative3D: Task created → $taskId');
        return taskId;
      }

      AppLogger.error(
        'Generative3D: Task creation failed (${response.statusCode}): ${response.data}',
      );
      return null;
    } catch (e, st) {
      AppLogger.error('Generative3D: Task creation error', e, st);
      return null;
    }
  }

  // ── Task Polling ──────────────────────────────────────────

  /// Poll task status and retrieve the GLB model URL when complete.
  static Future<GenerationResult> getTaskResult(String taskId) async {
    final apiKey = AppConstants.meshyApiKey;
    if (apiKey.isEmpty) {
      return const GenerationResult(status: GenerationStatus.noApiKey);
    }

    try {
      final response = await ApiClient.instance.get(
        '${AppConstants.meshyApiBaseUrl}/image-to-3d/$taskId',
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKey',
          },
        ),
      );

      if (response.statusCode == 200) {
        final dynamic responseData = response.data;
        final data = responseData is Map<String, dynamic>
            ? responseData
            : jsonDecode(responseData as String) as Map<String, dynamic>;
        final status = data['status'] as String? ?? '';
        final progress = data['progress'] as int? ?? 0;

        switch (status.toUpperCase()) {
          case 'SUCCEEDED':
            final modelUrls = data['model_urls'] as Map<String, dynamic>?;
            final glbUrl = modelUrls?['glb'] as String?;
            AppLogger.success('Generative3D: Task $taskId SUCCEEDED → $glbUrl');
            return GenerationResult(
              status: GenerationStatus.succeeded,
              glbUrl: glbUrl,
              progress: 100,
            );

          case 'FAILED':
          case 'EXPIRED':
            final error = data['task_error']?['message'] as String? ?? 'Unknown error';
            AppLogger.error('Generative3D: Task $taskId FAILED → $error');
            return GenerationResult(
              status: GenerationStatus.failed,
              errorMessage: error,
            );

          case 'IN_PROGRESS':
            AppLogger.info('Generative3D: Task $taskId in progress ($progress%)');
            return GenerationResult(
              status: GenerationStatus.inProgress,
              progress: progress,
            );

          default: // PENDING
            AppLogger.info('Generative3D: Task $taskId pending');
            return const GenerationResult(
              status: GenerationStatus.pending,
              progress: 0,
            );
        }
      }

      return GenerationResult(
        status: GenerationStatus.failed,
        errorMessage: 'HTTP ${response.statusCode}',
      );
    } catch (e, st) {
      AppLogger.error('Generative3D: Polling error', e, st);
      return GenerationResult(
        status: GenerationStatus.failed,
        errorMessage: e.toString(),
      );
    }
  }

  // ── Model Resolution (Fallback System) ─────────────────────

  /// Resolve the best available 3D model URL for a plant.
  ///
  /// Priority:
  /// 1. Custom generated model URL (if available)
  /// 2. Archetype base model asset path (always available)
  static String resolveModelUrl({
    String? generatedModelUrl,
    required PlantArchetype archetype,
  }) {
    if (generatedModelUrl != null && generatedModelUrl.isNotEmpty) {
      AppLogger.info(
        'Generative3D: Using custom model → $generatedModelUrl',
      );
      return generatedModelUrl;
    }

    final config = archetypeConfigs[archetype]!;
    AppLogger.info(
      'Generative3D: Fallback to archetype model → ${config.baseModelAsset}',
    );
    return config.baseModelAsset;
  }
}
