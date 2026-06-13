import 'dart:io';

import 'package:attendance_app/screens/home_screen.dart' show AttendanceAction;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

abstract class FaceScanEvent {
  const FaceScanEvent();
}

class ScanStarted extends FaceScanEvent {
  final String referencePhotoUrl;
  final AttendanceAction action;
  final bool isFrontCamera;
  final int sensorOrientation;

  const ScanStarted({
    required this.referencePhotoUrl,
    required this.action,
    required this.isFrontCamera,
    required this.sensorOrientation,
  });
}

class FrameAvailable extends FaceScanEvent {
  final InputImage inputImage;
  const FrameAvailable(this.inputImage);
}

class ProbeCaptured extends FaceScanEvent {
  final File probeFile;
  const ProbeCaptured(this.probeFile);
}

class ScanReset extends FaceScanEvent {
  const ScanReset();
}
