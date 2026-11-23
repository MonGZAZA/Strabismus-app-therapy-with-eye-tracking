import 'dart:async';
import 'package:flutter/material.dart';
import 'package:visionalign/services/eyedid_service.dart';
import 'package:visionalign/pages/global.dart' show CalibrationData;
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';

/// Nine-point “click-free” calibration.
/// ➊ Shows a red dot.  
/// ➋ Records raw gaze for 1.5 s.  
/// ➌ Moves to the next dot.  
/// ➍ When all nine are done → fits 2-D affine and stores it in [CalibrationData].
class CalibrationPage extends StatefulWidget {
  const CalibrationPage({Key? key}) : super(key: key);
  @override
  State<CalibrationPage> createState() => _CalibrationPageState();
}

class _CalibrationPageState extends State<CalibrationPage> {
  // ---------- constants ----------
  static const int _pointCount           = 9;
  static const int _collectMsPerPoint    = 1500;
  static const Duration _preCollectDelay = Duration(milliseconds: 500);

  // ---------- raw data store ----------
  final List<List<double>> _rawXs = List.generate(_pointCount, (_) => []);
  final List<List<double>> _rawYs = List.generate(_pointCount, (_) => []);

  // ---------- runtime state ----------
  late final List<Offset> _truePoints;           // screen positions of 9 dots
  int   _currentIndex   = 0;
  bool  _isCollecting   = false;
  Offset? _currentTrue;                          // null until first layout pass

  // ---------- gaze stream ----------
  final _plugin = EyeDIDService().plugin;
  StreamSubscription<dynamic>? _sub;

  // ---------------------------------------------------------------------------
  // lifecycle
  // ---------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();

    // Wait for first layout → we know the screen size.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _initTruePoints(context);
      _currentTrue = _truePoints.first;

      // Start the shared tracker
      await EyeDIDService().start();
      _sub = _plugin.getTrackingEvent().listen(_onGaze);

      // Kick off calibration loop
      _showNextPoint();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    // Do *not* release the tracker, just stop streaming
    EyeDIDService().stop();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // helpers
  // ---------------------------------------------------------------------------
  void _initTruePoints(BuildContext ctx) {
    final sz  = MediaQuery.of(ctx).size;
    final xs  = [0.1 * sz.width, 0.5 * sz.width, 0.9 * sz.width];
    final ys  = [0.1 * sz.height, 0.5 * sz.height, 0.9 * sz.height];

    _truePoints = [
      Offset(xs[0], ys[0]), Offset(xs[1], ys[0]), Offset(xs[2], ys[0]),
      Offset(xs[0], ys[1]), Offset(xs[1], ys[1]), Offset(xs[2], ys[1]),
      Offset(xs[0], ys[2]), Offset(xs[1], ys[2]), Offset(xs[2], ys[2]),
    ];
  }

  void _onGaze(dynamic evt) {
    if (!_isCollecting) return;

    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    _rawXs[_currentIndex].add(info.gazeInfo.gaze.x);
    _rawYs[_currentIndex].add(info.gazeInfo.gaze.y);
  }

  // -- main loop --------------------------------------------------------------
  Future<void> _showNextPoint() async {
    if (_currentIndex >= _pointCount) {
      _finishCalibration();
      return;
    }

    setState(() => _currentTrue = _truePoints[_currentIndex]);

    // small delay so the user can move their eyes
    await Future.delayed(_preCollectDelay);

    setState(() => _isCollecting = true);
    await Future.delayed(Duration(milliseconds: _collectMsPerPoint));
    setState(() => _isCollecting = false);

    _currentIndex++;
    _showNextPoint();
  }

  // -- solve affine -----------------------------------------------------------
  void _finishCalibration() {
    final averages = List<Offset>.generate(_pointCount, (i) {
      final xs = _rawXs[i];
      final ys = _rawYs[i];
      if (xs.isEmpty || ys.isEmpty) return Offset.zero;
      final ax = xs.reduce((a, b) => a + b) / xs.length;
      final ay = ys.reduce((a, b) => a + b) / ys.length;
      return Offset(ax, ay);
    });

    final params = _solveAffine(averages, _truePoints);
    if (params.length == 6) CalibrationData.setAffine(params);

    EyeDIDService().stop();
    Navigator.pop(context);
  }

  /// Ordinary-least-squares 6-parameter affine fit.
  List<double> _solveAffine(List<Offset> raw, List<Offset> tru) {
    const int N = 6;
    if (raw.length != tru.length || raw.length < 3) {
      return [1, 0, 0, 1, 0, 0];
    }

    // Build normal equations  ( Xᵀ·X ) p = Xᵀ·Y
    List<List<double>> M = List.generate(N, (_) => List.filled(N, 0.0));
    List<double> V = List.filled(N, 0.0);

    for (var i = 0; i < raw.length; i++) {
      final rx = raw[i].dx, ry = raw[i].dy;
      final tx = tru[i].dx, ty = tru[i].dy;

      List<double> rowX = [rx, ry, 0, 0, 1, 0];
      List<double> rowY = [0, 0, rx, ry, 0, 1];

      for (int j = 0; j < N; j++) {
        for (int k = 0; k < N; k++) {
          M[j][k] += rowX[j] * rowX[k] + rowY[j] * rowY[k];
        }
        V[j] += rowX[j] * tx + rowY[j] * ty;
      }
    }
    return _gaussElim(M, V);
  }

  List<double> _gaussElim(List<List<double>> A, List<double> b) {
    const int N = 6;
    for (int p = 0; p < N; p++) {
      // pivot
      int max = p;
      for (int i = p + 1; i < N; i++) {
        if (A[i][p].abs() > A[max][p].abs()) max = i;
      }
      var tmpRow = A[p];   A[p] = A[max];   A[max] = tmpRow;
      var tmpVal = b[p];   b[p] = b[max];   b[max] = tmpVal;

      final piv = A[p][p];
      if (piv.abs() < 1e-12) continue;

      for (int j = p; j < N; j++) A[p][j] /= piv;
      b[p] /= piv;

      for (int i = 0; i < N; i++) {
        if (i == p) continue;
        final f = A[i][p];
        for (int j = p; j < N; j++) A[i][j] -= f * A[p][j];
        b[i] -= f * b[p];
      }
    }
    return b;
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (_currentTrue == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // spinner while collecting samples
          if (_isCollecting)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Calibrating…',
                      style: TextStyle(color: Colors.white, fontSize: 18)),
                  SizedBox(height: 12),
                  CircularProgressIndicator(color: Colors.white),
                ],
              ),
            ),

          // red fixation dot
          Positioned(
            left: _currentTrue!.dx - 8,
            top : _currentTrue!.dy - 8,
            child: Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
