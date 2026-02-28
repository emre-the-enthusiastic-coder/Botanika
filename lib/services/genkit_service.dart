import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/api_client.dart';
import '../core/utils/app_logger.dart';

class GenkitAnalysisResult {
  final String species;
  final num confidence;
  final String careNote;
  final Uint8List? imageBytes;

  const GenkitAnalysisResult({
    required this.species,
    required this.confidence,
    required this.careNote,
    this.imageBytes,
  });
}

class GenkitService {
  GenkitService._();

  /// Pass an image to the Genkit proxy to get species analysis and a generated Pixar-style image.
  static Future<GenkitAnalysisResult> analyzeAndGeneratePlant(Uint8List imageBytes) async {
    final base64Image = base64Encode(imageBytes);

    try {
      AppLogger.info('Calling Genkit proxy for analysis and image generation...');
      
      // Get the Firebase auth token if user is signed in
      final user = FirebaseAuth.instance.currentUser;
      String? token;
      if (user != null) {
        token = await user.getIdToken();
      }

      final response = await ApiClient.instance.post(
        '${AppConstants.firebaseFunctionsBaseUrl}/analyzeAndGeneratePlantProxy',
        data: {'imageBase64': base64Image},
        options: Options(
          headers: token != null ? {'Authorization': 'Bearer $token'} : null,
          // Since image generation can take a long time
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data is Map ? response.data : jsonDecode(response.data as String);
        final species = data['species'] as String? ?? 'unknown';
        final confidence = data['confidence'] as num? ?? 0;
        final careNote = data['careNote'] as String? ?? '';
        final base64GeneratedImage = data['imageBase64'] as String?;

        Uint8List? generatedBytes;
        if (base64GeneratedImage != null && base64GeneratedImage.isNotEmpty) {
          generatedBytes = base64Decode(base64GeneratedImage);
        }

        return GenkitAnalysisResult(
          species: species,
          confidence: confidence,
          careNote: careNote,
          imageBytes: generatedBytes,
        );
      } else {
        throw Exception('Failed with status code: ${response.statusCode}');
      }
    } catch (e, st) {
      AppLogger.error('Genkit Service Error', e, st);
      throw Exception('Could not analyze and generate plant image');
    }
  }

  /// Save the generated image according to the user tier (Guest -> Local, Google -> Storage)
  static Future<String?> saveGeneratedImage(Uint8List imageBytes, String plantId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return null;
    }

    try {
      if (user.isAnonymous) {
        // Local storage for guests
        final directory = await getApplicationDocumentsDirectory();
        final path = '${directory.path}/plant_$plantId.jpg';
        final file = File(path);
        await file.writeAsBytes(imageBytes);
        AppLogger.info('Image saved locally: $path');
        return path;
      } else {
        // Firebase storage for proper users
        final ref = FirebaseStorage.instance.ref().child('users/${user.uid}/plants/plant_$plantId.jpg');
        await ref.putData(imageBytes);
        final downloadUrl = await ref.getDownloadURL();
        AppLogger.info('Image saved to Firebase Storage: $downloadUrl');
        return downloadUrl;
      }
    } catch (e, st) {
      AppLogger.error('Error saving image', e, st);
      return null;
    }
  }
}
