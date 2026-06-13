import 'dart:ui';

import 'package:equatable/equatable.dart';

enum ScanStatus {
  initializing,
  scanning,
  capturing,
  comparing,
  submitting,
  success,
  failed,
}

class FaceScanState extends Equatable {
  final ScanStatus status;
  final String instruction;
  final double progress;

  // Yuzning xom rasm ichidagi joylashuvi (ML Kit qaytargani)
  final Rect? faceBox;
  // ML Kit'ga uzatilgan xom rasmning o'lchami (rotation qo'llanmagan)
  final Size? imageSize;
  // Rotation kompensatsiya darajasi (sensorOrientation)
  final int sensorOrientation;
  final bool isFrontCamera;

  final bool referenceReady;
  final String? errorMessage;
  final double? similarity;

  // Diagnostika
  final int frameCount;
  final int facesSeen;

  const FaceScanState({
    this.status = ScanStatus.initializing,
    this.instruction = '',
    this.progress = 0.0,
    this.faceBox,
    this.imageSize,
    this.sensorOrientation = 0,
    this.isFrontCamera = true,
    this.referenceReady = false,
    this.errorMessage,
    this.similarity,
    this.frameCount = 0,
    this.facesSeen = 0,
  });

  FaceScanState copyWith({
    ScanStatus? status,
    String? instruction,
    double? progress,
    Rect? faceBox,
    bool clearFaceBox = false,
    Size? imageSize,
    int? sensorOrientation,
    bool? isFrontCamera,
    bool? referenceReady,
    String? errorMessage,
    bool clearError = false,
    double? similarity,
    int? frameCount,
    int? facesSeen,
  }) {
    return FaceScanState(
      status: status ?? this.status,
      instruction: instruction ?? this.instruction,
      progress: progress ?? this.progress,
      faceBox: clearFaceBox ? null : (faceBox ?? this.faceBox),
      imageSize: imageSize ?? this.imageSize,
      sensorOrientation: sensorOrientation ?? this.sensorOrientation,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
      referenceReady: referenceReady ?? this.referenceReady,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      similarity: similarity ?? this.similarity,
      frameCount: frameCount ?? this.frameCount,
      facesSeen: facesSeen ?? this.facesSeen,
    );
  }

  @override
  List<Object?> get props => [
        status,
        instruction,
        progress,
        faceBox,
        imageSize,
        sensorOrientation,
        isFrontCamera,
        referenceReady,
        errorMessage,
        similarity,
        frameCount,
        facesSeen,
      ];
}
