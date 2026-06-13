import 'dart:io';

import 'package:attendance_app/blocs/face_scan/face_scan_bloc.dart';
import 'package:attendance_app/blocs/face_scan/face_scan_event.dart';
import 'package:attendance_app/blocs/face_scan/face_scan_state.dart';
import 'package:attendance_app/screens/home_screen.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';

class FaceScanScreen extends StatelessWidget {
  final String referencePhotoUrl;
  final AttendanceAction action;

  const FaceScanScreen({
    super.key,
    required this.referencePhotoUrl,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FaceScanBloc(),
      child: _FaceScanView(
        referencePhotoUrl: referencePhotoUrl,
        action: action,
      ),
    );
  }
}

class _FaceScanView extends StatefulWidget {
  final String referencePhotoUrl;
  final AttendanceAction action;

  const _FaceScanView({
    required this.referencePhotoUrl,
    required this.action,
  });

  @override
  State<_FaceScanView> createState() => _FaceScanViewState();
}

class _FaceScanViewState extends State<_FaceScanView> {
  CameraController? _camera;
  CameraDescription? _desc;
  bool _ready = false;
  bool _capturing = false;
  bool _errorShown = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final cam = await Permission.camera.request();
    if (!cam.isGranted) {
      _failHard('Kamera ruxsati yo\'q');
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _failHard('Kamera topilmadi');
        return;
      }
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _desc = front;

      final controller = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,

        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.yuv420
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      await controller.setFocusMode(FocusMode.auto);
      if (!mounted) return;
      _camera = controller;
      setState(() => _ready = true);

      context.read<FaceScanBloc>().add(ScanStarted(
            referencePhotoUrl: widget.referencePhotoUrl,
            action: widget.action,
            isFrontCamera: front.lensDirection == CameraLensDirection.front,
            sensorOrientation: front.sensorOrientation,
          ));

      await controller.startImageStream(_onCameraImage);
    } catch (e) {
      _failHard('Kamera xatosi: $e');
    }
  }

  void _onCameraImage(CameraImage image) {
    final input = _toInputImage(image);
    if (input == null) return;
    if (!mounted) return;
    context.read<FaceScanBloc>().add(FrameAvailable(input));
  }

  InputImage? _toInputImage(CameraImage image) {
    final desc = _desc;
    if (desc == null) return null;
    final rotation =
        InputImageRotationValue.fromRawValue(desc.sensorOrientation);
    if (rotation == null) return null;

    if (image.format.group == ImageFormatGroup.bgra8888 &&
        image.planes.length == 1) {
      final plane = image.planes.first;
      return InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.bgra8888,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    }
    if (image.format.group == ImageFormatGroup.yuv420) {
      final bytes = _concatenatePlanes(image.planes);
      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    }
    return null;
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final buf = WriteBuffer();
    for (final p in planes) {
      buf.putUint8List(p.bytes);
    }
    return buf.done().buffer.asUint8List();
  }

  Future<void> _capture() async {
    if (_capturing || _camera == null) return;
    _capturing = true;
    try {
      if (_camera!.value.isStreamingImages) {
        await _camera!.stopImageStream();
      }
      final XFile shot = await _camera!.takePicture();
      if (!mounted) return;
      context.read<FaceScanBloc>().add(ProbeCaptured(File(shot.path)));
    } catch (e) {
      debugPrint('[UI] capture error: $e');
      _capturing = false;
    }
  }

  void _failHard(String msg) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xato'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context, false);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    final cam = _camera;
    if (cam != null) {
      if (cam.value.isStreamingImages) {
        cam.stopImageStream().then((_) => cam.dispose()).catchError((_) {
          cam.dispose();
        });
      } else {
        cam.dispose();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.action == AttendanceAction.checkIn
            ? 'Check-in'
            : 'Check-out'),
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : MultiBlocListener(
              listeners: [
                BlocListener<FaceScanBloc, FaceScanState>(
                  listenWhen: (a, b) => a.status != b.status,
                  listener: (ctx, st) {
                    if (st.status == ScanStatus.capturing) {
                      _capture();
                    } else if (st.status == ScanStatus.success) {
                      Navigator.pop(context, true);
                    } else if (st.status == ScanStatus.failed && !_errorShown) {
                      _errorShown = true;
                      _showFailDialog(st.errorMessage ?? 'Xato');
                    }
                  },
                ),
              ],
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _CameraSection(
                    controller: _camera!,
                    isFrontCamera:
                        _desc?.lensDirection == CameraLensDirection.front,
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _BottomPanel(),
                  ),
                ],
              ),
            ),
    );
  }

  void _showFailDialog(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xato'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context, false);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// Kamera + mask overlay. Bloc state'idan alohida ravishda BlocSelector
// orqali faqat o'zgargan qismi rebuild bo'ladi.
class _CameraSection extends StatelessWidget {
  final CameraController controller;
  final bool isFrontCamera;
  const _CameraSection({
    required this.controller,
    required this.isFrontCamera,
  });

  @override
  Widget build(BuildContext context) {
    // Portret rejimda preview nisbati teskari olinadi.
    final previewRatio = 1 / controller.value.aspectRatio;

    // Old kamera default tarzda mirror (ko'zgu) bo'lib chiqadi.
    // Uni "oddiy kameradek" qilish uchun horizontal flip qaytarib qo'yamiz.
    // Faqat preview va overlay birga flip qilinsa, ML Kit koordinatalari
    // tabiiy ravishda mos keladi (qo'shimcha mirror hisob-kitobi kerak emas).
    Widget previewWithOverlay = Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(controller),
        BlocSelector<FaceScanBloc, FaceScanState, _FaceOverlayData>(
          selector: (s) => _FaceOverlayData(
            faceBox: s.faceBox,
            imageSize: s.imageSize,
            sensorOrientation: s.sensorOrientation,
            status: s.status,
          ),
          builder: (_, data) => IgnorePointer(
            child: CustomPaint(
              painter: _FaceMaskPainter(data),
            ),
          ),
        ),
      ],
    );

    if (isFrontCamera) {
      previewWithOverlay = Transform.scale(
        scaleX: -1,
        scaleY: 1,
        child: previewWithOverlay,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenRatio = constraints.maxWidth / constraints.maxHeight;
        final scale = previewRatio < screenRatio
            ? screenRatio / previewRatio
            : previewRatio / screenRatio;
        return ClipRect(
          child: Transform.scale(
            scale: scale,
            child: Center(
              child: AspectRatio(
                aspectRatio: previewRatio,
                child: previewWithOverlay,
              ),
            ),
          ),
        );
      },
    );
  }
}

@immutable
class _FaceOverlayData {
  final Rect? faceBox;
  final Size? imageSize;
  final int sensorOrientation;
  final ScanStatus status;

  const _FaceOverlayData({
    required this.faceBox,
    required this.imageSize,
    required this.sensorOrientation,
    required this.status,
  });

  @override
  bool operator ==(Object other) =>
      other is _FaceOverlayData &&
      other.faceBox == faceBox &&
      other.imageSize == imageSize &&
      other.sensorOrientation == sensorOrientation &&
      other.status == status;

  @override
  int get hashCode =>
      Object.hash(faceBox, imageSize, sensorOrientation, status);
}

class _FaceMaskPainter extends CustomPainter {
  final _FaceOverlayData data;
  _FaceMaskPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final box = data.faceBox;
    final imgSize = data.imageSize;
    if (box == null || imgSize == null) return;

    // ML Kit bounding box rotation qo'llangan upright fazoda keladi.
    // Demak agar sensor 90/270 burchak bilan aylantirilsa, upright o'lcham
    // (imgSize.height, imgSize.width) bo'ladi.
    final rot = data.sensorOrientation;
    final uprightW =
        (rot == 90 || rot == 270) ? imgSize.height : imgSize.width;
    final uprightH =
        (rot == 90 || rot == 270) ? imgSize.width : imgSize.height;

    final sx = size.width / uprightW;
    final sy = size.height / uprightH;

    final left = box.left * sx;
    final top = box.top * sy;
    final w = box.width * sx;
    final h = box.height * sy;

    // Painter overlay'i CameraPreview bilan birga Transform.scale(-1, 1)
    // ichida bo'ladi (agar front camera bo'lsa). Shu sababli bu yerda
    // qo'shimcha mirror hisob-kitobi kerak emas.
    final rect = Rect.fromLTWH(left, top, w, h);
    final color = data.status == ScanStatus.scanning
        ? Colors.greenAccent
        : Colors.yellowAccent;

    // Tashqi oval
    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawOval(rect.inflate(8), outline);

    // Burchak markerlari
    final markerLen = w * 0.18;
    final marker = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final r = rect.inflate(8);
    // Top-left
    canvas.drawLine(r.topLeft, r.topLeft.translate(markerLen, 0), marker);
    canvas.drawLine(r.topLeft, r.topLeft.translate(0, markerLen), marker);
    // Top-right
    canvas.drawLine(r.topRight, r.topRight.translate(-markerLen, 0), marker);
    canvas.drawLine(r.topRight, r.topRight.translate(0, markerLen), marker);
    // Bottom-left
    canvas.drawLine(r.bottomLeft, r.bottomLeft.translate(markerLen, 0), marker);
    canvas.drawLine(r.bottomLeft, r.bottomLeft.translate(0, -markerLen), marker);
    // Bottom-right
    canvas.drawLine(
        r.bottomRight, r.bottomRight.translate(-markerLen, 0), marker);
    canvas.drawLine(
        r.bottomRight, r.bottomRight.translate(0, -markerLen), marker);
  }

  @override
  bool shouldRepaint(covariant _FaceMaskPainter old) => old.data != data;
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FaceScanBloc, FaceScanState>(
      buildWhen: (a, b) =>
          a.instruction != b.instruction ||
          a.progress != b.progress ||
          a.status != b.status,
      builder: (context, s) {
        final showSpinner = s.status == ScanStatus.capturing ||
            s.status == ScanStatus.comparing ||
            s.status == ScanStatus.submitting;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          color: Colors.black.withValues(alpha: 0.6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: s.progress,
                  minHeight: 6,
                  backgroundColor: Colors.white24,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.instruction,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (showSpinner) ...[
                const SizedBox(height: 16),
                const CircularProgressIndicator(color: Colors.white),
              ],
            ],
          ),
        );
      },
    );
  }
}
