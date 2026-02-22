import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../core/models/plant_archetype.dart';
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
      final base64Image = base64Encode(imageBytes);

      final response = await http.post(
        Uri.parse('${AppConstants.plantIdBaseUrl}/identification'),
        headers: {
          'Content-Type': 'application/json',
          'Api-Key': AppConstants.plantIdApiKey,
        },
        body: jsonEncode({
          'images': [base64Image],
          'similar_images': false,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final suggestions = (data['result']?['classification']?['suggestions'] as List?)
            ?? [];

        if (suggestions.isNotEmpty) {
          final topMatch = suggestions.first['name'] as String?;
          AppLogger.success('Plant identified: $topMatch');
          return topMatch?.toLowerCase();
        }
      }

      AppLogger.error('Plant.id response: ${response.statusCode}');
      return null;
    } catch (e, st) {
      AppLogger.error('Plant identification failed', e, st);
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
