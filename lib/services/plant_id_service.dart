import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/app_constants.dart';
import '../core/models/plant_archetype.dart';
import '../core/utils/api_client.dart';
import '../core/utils/app_logger.dart';
import 'archetype_mapper.dart';

/// Client for the Plant.id API.
/// Sends a compressed image and returns the best-match species string.
class PlantIdService {
  PlantIdService._();

  /// Identify a plant from image bytes.
  /// Returns the species common name (lowercase) or `null` on failure.
  static Future<String?> identifyPlant(Uint8List imageBytes) async {
    try {
      final proxyUrl = AppConstants.plantIdProxyUrl.trim();
      if (proxyUrl.isEmpty) {
        AppLogger.error('Plant.id proxy URL is missing. Set PLANT_ID_PROXY_URL in .env');
        return null;
      }

      final base64Image = base64Encode(imageBytes);
      final currentUser = FirebaseAuth.instance.currentUser;
      final idToken = await currentUser?.getIdToken();

      final response = await ApiClient.instance.post(
        proxyUrl,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            if (idToken != null) 'Authorization': 'Bearer $idToken',
          },
        ),
        data: {
          'imageBase64': base64Image,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic responseData = response.data;
        final data = responseData is Map<String, dynamic>
            ? responseData
            : jsonDecode(responseData as String) as Map<String, dynamic>;
        final species = data['species'] as String?;

        if (species != null && species.isNotEmpty) {
          AppLogger.success('Plant identified via proxy: $species');
          return species.toLowerCase();
        }
      }

      AppLogger.error('Plant proxy response: ${response.statusCode}');
      return null;
    } catch (e, st) {
      AppLogger.error('Plant identification via proxy failed', e, st);
      return null;
    }
  }

  /// Map a species string to its 3D archetype + visual config.
  ///
  /// Replaces the old static `mapSpeciesToModel` approach.
  /// Now uses [ArchetypeMapper] for scalable species → archetype resolution.
  static ArchetypeResult mapSpeciesToArchetype(String? species) {
    return ArchetypeMapper.mapSpecies(species);
  }

  /// Legacy compatibility: map species to a model path string.
  /// Prefer [mapSpeciesToArchetype] for new code.
  @Deprecated('Use mapSpeciesToArchetype instead')
  static String mapSpeciesToModel(String? species) {
    final result = ArchetypeMapper.mapSpecies(species);
    return result.baseModelUrl;
  }
}
