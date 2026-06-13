import 'dart:io';

import 'package:attendance_app/blocs/face_scan/face_scan_event.dart';
import 'package:attendance_app/blocs/face_scan/face_scan_state.dart';
import 'package:attendance_app/screens/home_screen.dart' show AttendanceAction;
import 'package:attendance_app/services/api_service.dart';
import 'package:attendance_app/services/face_recognition_service.dart';
import 'package:attendance_app/services/liveness_detection_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:path_provider/path_provider.dart';

class FaceScanBloc extends Bloc<FaceScanEvent, FaceScanState> {
  final FaceDetector _detector;
  final LivenessDetectionService _liveness;
  final FaceRecognitionService _faceRec;

  bool _processingFrame = false;
  bool _finalized = false;
  List<double>? _referenceEmbedding;
  AttendanceAction? _action;

  FaceScanBloc({
    FaceDetector? detector,
    LivenessDetectionService? liveness,
    FaceRecognitionService? faceRec,
  })  : _detector = detector ??
            FaceDetector(
              options: FaceDetectorOptions(
                enableContours: false,
                enableLandmarks: true,
                enableClassification: true,
                enableTracking: false,
                performanceMode: FaceDetectorMode.accurate,
                minFaceSize: 0.1,
              ),
            ),
        _liveness = liveness ?? LivenessDetectionService(),
        _faceRec = faceRec ?? FaceRecognitionService(),
        super(const FaceScanState()) {
    on<ScanStarted>(_onStarted);
    on<FrameAvailable>(_onFrame);
    on<ProbeCaptured>(_onProbe);
    on<ScanReset>(_onReset);
  }

  Future<void> _onStarted(ScanStarted ev, Emitter<FaceScanState> emit) async {
    _liveness.reset();
    _finalized = false;
    _action = ev.action;
    _referenceEmbedding = null;

    emit(state.copyWith(
      status: ScanStatus.scanning,
      instruction: _liveness.currentInstruction,
      progress: 0,
      isFrontCamera: ev.isFrontCamera,
      sensorOrientation: ev.sensorOrientation,
      referenceReady: false,
      clearError: true,
      clearFaceBox: true,
    ));

    debugPrint('[Bloc] Started — downloading reference...');
    await _faceRec.initialize();
    // Reference rasm fonida yuklanadi
    _loadReference(ev.referencePhotoUrl);
  }

  Future<void> _loadReference(String url) async {
    try {
      final bytes = await ApiService.downloadBytes(url);
      final dir = await getTemporaryDirectory();
      final file = File(
          '${dir.path}/ref_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes);
      final emb = await _faceRec.processImageFile(file);
      _referenceEmbedding = emb;
      if (emb != null) {
        debugPrint('[Bloc] reference embedding READY (${emb.length} dim)');
      } else {
        debugPrint('[Bloc] reference embedding FAILED (no face in profile)');
      }
    } catch (e) {
      debugPrint('[Bloc] _loadReference error: $e');
    }
  }

  Future<void> _onFrame(
      FrameAvailable ev, Emitter<FaceScanState> emit) async {
    if (_processingFrame || _finalized) return;
    if (state.status != ScanStatus.scanning) return;
    _processingFrame = true;

    final newFrameCount = state.frameCount + 1;
    try {
      final faces = await _detector.processImage(ev.inputImage);
      if (faces.isEmpty) {
        if (newFrameCount % 15 == 0) {
          debugPrint('[Bloc] frame=$newFrameCount no face');
        }
        emit(state.copyWith(
          instruction: 'Yuzingizni kameraga ko\'rsating',
          clearFaceBox: true,
          frameCount: newFrameCount,
        ));
        return;
      }
      final face = faces.reduce((a, b) =>
          (a.boundingBox.width * a.boundingBox.height) >
                  (b.boundingBox.width * b.boundingBox.height)
              ? a
              : b);
      final newFacesSeen = state.facesSeen + 1;

      if (newFacesSeen % 10 == 0) {
        debugPrint(
            '[Bloc] face #$newFacesSeen smile=${face.smilingProbability} '
            'leftEye=${face.leftEyeOpenProbability} '
            'rightEye=${face.rightEyeOpenProbability} '
            'angleX=${face.headEulerAngleX} angleY=${face.headEulerAngleY}');
      }

      final res = _liveness.update(face);

      emit(state.copyWith(
        instruction: res['instruction'] as String,
        progress: res['progress'] as double,
        faceBox: face.boundingBox,
        imageSize: ev.inputImage.metadata?.size,
        frameCount: newFrameCount,
        facesSeen: newFacesSeen,
      ));

      if (res['completed'] == true && !_finalized) {
        _finalized = true;
        debugPrint('[Bloc] liveness completed -> capture');
        emit(state.copyWith(
          status: ScanStatus.capturing,
          instruction: 'Tayyor! Rasm olinmoqda...',
          progress: 1.0,
        ));
      }
    } catch (e, st) {
      debugPrint('[Bloc] frame error: $e\n$st');
    } finally {
      _processingFrame = false;
    }
  }

  Future<void> _onProbe(
      ProbeCaptured ev, Emitter<FaceScanState> emit) async {
    emit(state.copyWith(
      status: ScanStatus.comparing,
      instruction: 'Yuz solishtirilmoqda...',
    ));

    // Reference hali yuklanyaptimi?
    int waited = 0;
    while (_referenceEmbedding == null && waited < 50) {
      await Future.delayed(const Duration(milliseconds: 200));
      waited++;
    }
    if (_referenceEmbedding == null) {
      emit(state.copyWith(
        status: ScanStatus.failed,
        errorMessage: 'Profil rasmidan yuz topib bo\'lmadi',
      ));
      return;
    }

    final probe = await _faceRec.processImageFile(ev.probeFile);
    if (probe == null) {
      debugPrint('[Bloc] probe embedding FAILED');
      emit(state.copyWith(
        status: ScanStatus.failed,
        errorMessage: 'Yuzingizni topa olmadim. Qayta urinib ko\'ring.',
      ));
      return;
    }

    final sim = _faceRec.compareFaces(probe, _referenceEmbedding!);
    debugPrint('[Bloc] similarity = ${sim.toStringAsFixed(3)}');

    const threshold = 0.5;
    if (sim < threshold) {
      emit(state.copyWith(
        status: ScanStatus.failed,
        similarity: sim,
        errorMessage:
            'Yuz mos kelmadi (${(sim * 100).toStringAsFixed(1)}%)',
      ));
      return;
    }

    emit(state.copyWith(
      status: ScanStatus.submitting,
      instruction: 'Yuborilmoqda...',
      similarity: sim,
    ));

    try {
      if (_action == AttendanceAction.checkIn) {
        await ApiService.checkIn();
      } else {
        await ApiService.checkOut();
      }
      debugPrint('[Bloc] attendance OK');
      emit(state.copyWith(status: ScanStatus.success));
    } on ApiException catch (e) {
      debugPrint('[Bloc] attendance error: ${e.message}');
      emit(state.copyWith(
        status: ScanStatus.failed,
        errorMessage: e.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ScanStatus.failed,
        errorMessage: '$e',
      ));
    }
  }

  void _onReset(ScanReset ev, Emitter<FaceScanState> emit) {
    _liveness.reset();
    _finalized = false;
    emit(state.copyWith(
      status: ScanStatus.scanning,
      instruction: _liveness.currentInstruction,
      progress: 0,
      clearError: true,
      clearFaceBox: true,
    ));
  }

  @override
  Future<void> close() {
    _detector.close();
    return super.close();
  }
}
