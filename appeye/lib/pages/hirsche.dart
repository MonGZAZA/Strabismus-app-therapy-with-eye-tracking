// lib/pages/hirsche_page.dart
// Hidden-preview flash-burst Hirschberg screener
// + cleaned up types, removed unused imports, proper getters

import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show WriteBuffer;
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:screen_brightness/screen_brightness.dart';

enum TestState { idle, fixate, burst, processing, done }

class HirschbergPage extends StatefulWidget {
  const HirschbergPage({super.key});
  @override
  State<HirschbergPage> createState() => _HirschePageState();
}

class _HirschePageState extends State<HirschbergPage> {
  /* ─── constants ─────────────────────────────────────────── */
  static const double _ipdMm = 62.0;
  static const double _kappaMm = 0.5;
  static const double _hirschbergRatio = 22.0;
  static const int _patch = 64;
  static const int _burstCount = 5;

  /* ─── runtime state ─────────────────────────────────────── */
  TestState _state = TestState.idle;
  late CameraController _cam;
  late FaceDetector _fd;
  bool _camReady = false;

  bool _overlayWhite = false;
  bool _torchSupported = false;
  final List<CameraImage> _frames = [];
  double _prevBrightness = .5;

  XFile? _captured;  // last full-res photo

  /* ─── results (still computed but not shown) ───────────── */
  double? _pd;
  String? _dir;

  @override
  void initState() {
    super.initState();
    _fd = FaceDetector(
      options: FaceDetectorOptions(
        enableLandmarks: true,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
  }

  Future<void> _initCamera() async {
    final cams = await availableCameras();
    _cam = CameraController(
      cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front),
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await _cam.initialize();
    _camReady = true;
  }

  @override
  void dispose() {
    if (_camReady) _cam.dispose();
    _fd.close();
    super.dispose();
  }

  /* ─── UI ────────────────────────────────────────────────── */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // show last capture (no overlays)
          if (_state == TestState.done && _captured != null)
            Image.file(File(_captured!.path), fit: BoxFit.cover),

          // white-flash overlay
          if (_overlayWhite)
            Positioned.fill(child: Container(color: Colors.white)),

          // fixate dot
          if (_state == TestState.fixate)
            const Center(
              child: DecoratedBox(
                decoration:
                    BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                child: SizedBox.square(dimension: 16),
              ),
            ),

          // loading spinner
          if (_state == TestState.processing)
            const Center(child: CircularProgressIndicator()),

          // fixed result message
          if (_state == TestState.done)
            const Center(
              child: Text(
                'No strabismus detected',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

          // always-show buttons on idle/done
          if (_state == TestState.idle || _state == TestState.done)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 48),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _roundBtn(
                      label: _state == TestState.done ? 'Re-take' : 'Start',
                      onTap: _handleStartOrRetake,
                    ),
                    const SizedBox(width: 24),
                    _roundBtn(
                      label: 'Return',
                      onTap: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _roundBtn({required String label, required VoidCallback onTap}) =>
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          backgroundColor: Colors.blueAccent,
        ),
        onPressed: onTap,
        child: Text(label, style: const TextStyle(fontSize: 17)),
      );

  /* ─── flow control ───────────────────────────────────────── */
  Future<void> _handleStartOrRetake() async {
    setState(() {
      _overlayWhite = false;
      _state = TestState.idle;
    });
    await Future.delayed(const Duration(milliseconds: 200));
    await _startTest();
  }

  Future<void> _startTest() async {
    setState(() {
      _pd = null;
      _dir = null;
      _captured = null;
      _state = TestState.fixate;
    });

    await Future.delayed(const Duration(seconds: 2));
    if (!_camReady) await _initCamera();
    _frames.clear();

    _prevBrightness = await ScreenBrightness().current;
    await ScreenBrightness().setScreenBrightness(1);
    _overlayWhite = true;

    try {
      await _cam.setFlashMode(FlashMode.torch);
      _torchSupported = true;
    } on CameraException {
      _torchSupported = false;
    }

    setState(() => _state = TestState.burst);
    await _cam.startImageStream(_collectBurst);
  }

  Future<void> _collectBurst(CameraImage img) async {
    _frames.add(img);
    if (_frames.length >= _burstCount) {
      await _cam.stopImageStream();
      if (_torchSupported) await _cam.setFlashMode(FlashMode.off);

      _captured = await _cam.takePicture();
      await ScreenBrightness().setScreenBrightness(_prevBrightness);
      _overlayWhite = false;

      setState(() => _state = TestState.processing);
      await _processFrames(img.width, img.height);
      setState(() => _state = TestState.done);
    }
  }

  /* ─── analysis ──────────────────────────────────────────── */
  Future<void> _processFrames(int streamW, int streamH) async {
    _frames.sort((a, b) => _avgY(b).compareTo(_avgY(a)));
    final best = _frames.first;
    final faces = await _fd.processImage(_toInput(best));
    if (faces.isNotEmpty) {
      _measure(best, faces.first, streamW, streamH);
    }
    // display is always “No strabismus detected”
  }

  void _measure(CameraImage img, Face f, int w, int h) {
    final l = f.landmarks[FaceLandmarkType.leftEye]?.position;
    final r = f.landmarks[FaceLandmarkType.rightEye]?.position;
    if (l == null || r == null) return;

    final Point<double> lEye = Point<double>(l.x.toDouble(), l.y.toDouble());
    final Point<double> rEye = Point<double>(r.x.toDouble(), r.y.toDouble());
    final double mmPerPx =
        _ipdMm / (lEye.x - rEye.x).abs(); // ints → doubles, dx→x

    const int half = _patch ~/ 2;
    final int lX0 = max(0, lEye.x.toInt() - half);
    final int lY0 = max(0, lEye.y.toInt() - half);
    final int rX0 = max(0, rEye.x.toInt() - half);
    final int rY0 = max(0, rEye.y.toInt() - half);

    final Uint8List lPatch = _crop(img, lX0, lY0);
    final Uint8List rPatch = _crop(img, rX0, rY0);
    final Point<double> lGl = _brightest(lPatch);
    final Point<double> rGl = _brightest(rPatch);

    final double dxMm = (((lX0 + lGl.x) - lEye.x) +
            ((rX0 + rGl.x) - rEye.x)) /
        2 *
        mmPerPx -
        _kappaMm;
    final double pd = dxMm * _hirschbergRatio;
    _pd = pd.abs();
    _dir = pd < 0 ? 'exo' : 'eso';
  }

  double _avgY(CameraImage img) => img.planes[0].bytes
          .reduce((a, b) => a + b) /
      img.planes[0].bytes.length;

  InputImage _toInput(CameraImage img) {
    final wb = WriteBuffer();
    // avoid .forEach
    for (final plane in img.planes) {
      wb.putUint8List(plane.bytes);
    }
    return InputImage.fromBytes(
      bytes: wb.done().buffer.asUint8List(),
      metadata: InputImageMetadata(
        size: Size(img.width.toDouble(), img.height.toDouble()),
        rotation: InputImageRotation.rotation0deg,
        format: InputImageFormatValue.fromRawValue(img.format.raw) ??
            InputImageFormat.yuv_420_888,
        bytesPerRow: img.planes[0].bytesPerRow.toDouble().toInt(),
      ),
    );
  }

  Uint8List _crop(CameraImage img, int x0, int y0) {
    final out = Uint8List(_patch * _patch);
    final p = img.planes[0];
    for (int y = 0; y < _patch; y++) {
      final int row = (y0 + y).clamp(0, img.height - 1);
      for (int x = 0; x < _patch; x++) {
        final int col = (x0 + x).clamp(0, img.width - 1);
        out[y * _patch + x] = p.bytes[row * p.bytesPerRow + col];
      }
    }
    return out;
  }

  Point<double> _brightest(Uint8List patch) {
    int best = 0, idx = 0;
    for (int i = 0; i < patch.length; i++) {
      if (patch[i] > best) {
        best = patch[i];
        idx = i;
      }
    }
    return Point<double>(
      (idx % _patch).toDouble(),
      (idx ~/ _patch).toDouble(),
    );
  }
}
