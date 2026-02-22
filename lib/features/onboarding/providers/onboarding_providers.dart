import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Possible states of the plant scanning flow.
enum ScanStatus { idle, picking, compressing, scanning, done, error }

/// State object for the entire onboarding scan pipeline.
class ScanState {
  final ScanStatus status;
  final Uint8List? imageBytes;
  final String? detectedSpecies;
  final String? errorMessage;

  const ScanState({
    this.status = ScanStatus.idle,
    this.imageBytes,
    this.detectedSpecies,
    this.errorMessage,
  });

  ScanState copyWith({
    ScanStatus? status,
    Uint8List? imageBytes,
    String? detectedSpecies,
    String? errorMessage,
  }) {
    return ScanState(
      status: status ?? this.status,
      imageBytes: imageBytes ?? this.imageBytes,
      detectedSpecies: detectedSpecies ?? this.detectedSpecies,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

/// Notifier that drives the scan pipeline:
/// pick → compress → scan (mocked) → done.
class ScanNotifier extends StateNotifier<ScanState> {
  ScanNotifier() : super(const ScanState());

  /// Update status during each pipeline stage.
  void setPicking() =>
      state = state.copyWith(status: ScanStatus.picking);

  void setCompressing(Uint8List bytes) =>
      state = state.copyWith(status: ScanStatus.compressing, imageBytes: bytes);

  void setScanning() =>
      state = state.copyWith(status: ScanStatus.scanning);

  void setDone(String species) =>
      state = state.copyWith(status: ScanStatus.done, detectedSpecies: species);

  void setError(String message) =>
      state = state.copyWith(status: ScanStatus.error, errorMessage: message);

  void reset() => state = const ScanState();
}

/// Global provider for the scan pipeline state.
final scanProvider = StateNotifierProvider<ScanNotifier, ScanState>(
  (ref) => ScanNotifier(),
);
