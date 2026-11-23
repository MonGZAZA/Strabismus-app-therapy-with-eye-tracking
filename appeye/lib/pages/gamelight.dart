// lib/pages/gamelight.dart
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:eyedid_flutter/eyedid_flutter.dart';
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';

import 'global.dart'; // takentime, lastplayed
import 'package:visionalign/services/eyedid_service.dart'; // singleton

class Gamelight extends StatefulWidget {
  @override
  _GamelightState createState() => _GamelightState();
}

class _GamelightState extends State<Gamelight> with TickerProviderStateMixin {
  // ── singleton plugin ────────────────────────────────────────────────
  final EyedidFlutter _plugin = EyeDIDService().plugin;
  StreamSubscription<dynamic>? _gazeSub;

  // ── gaze coords & smoothing ─────────────────────────────────────────
  double _rawX = 0.0, _rawY = 0.0;
  Offset _gazePos = Offset.zero;
  late AnimationController _gazeCtrl;
  late Animation<Offset> _gazeAnim;

  // ── layout / game state ─────────────────────────────────────────────
  Size _screenSize = Size.zero;
  final double _dotSize = 150.0;
  static const double _hitboxRadius = 90.0; // forgiving radius
  static const double margin = 30.0;

  late Offset _targetPos;
  bool _isRunning = false;
  int _discoverCount = 0;
  static const int _maxDiscoveries = 5;

  // timer
  late final Stopwatch _stopwatch = Stopwatch();

  // ────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    // smooth gaze cursor
    _gazeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );
    _gazeAnim = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_gazeCtrl)
      ..addListener(() => setState(() => _gazePos = _gazeAnim.value));
  }

  // ── gaze event ──────────────────────────────────────────────────────
  void _onGaze(dynamic evt) {
    if (!_isRunning) return;
    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    _rawX = info.gazeInfo.gaze.x.toDouble();
    _rawY = info.gazeInfo.gaze.y.toDouble();

    // 1) smooth cursor
    final newPos = Offset(_rawX - _dotSize / 2, _rawY - _dotSize / 2);
    _gazeAnim = Tween<Offset>(begin: _gazePos, end: newPos).animate(_gazeCtrl);
    _gazeCtrl
      ..reset()
      ..forward();

    // 2) hit-test
    final dist = (_targetPos - Offset(_rawX, _rawY)).distance;
    if (dist <= _hitboxRadius) {
      _discoverCount++;
      if (_discoverCount >= _maxDiscoveries) {
        _finishSession();
      } else {
        _teleportTarget();
      }
    }
  }

  // ── helpers ─────────────────────────────────────────────────────────
  void _teleportTarget() {
    final w = _screenSize.width - _dotSize - margin;
    final h = _screenSize.height - _dotSize - margin;
    setState(() {
      _targetPos = Offset(
        margin + Random().nextDouble() * w,
        margin + Random().nextDouble() * h,
      );
    });
  }

  Future<void> _startGame() async {
    _screenSize = MediaQuery.of(context).size;
    setState(() {
      _discoverCount = 0;
      _isRunning = true;
    });

    // reset timer
    _stopwatch
      ..reset()
      ..start();

    // start streaming
    await EyeDIDService().start();
    _gazeSub?.cancel();
    _gazeSub = _plugin.getTrackingEvent().listen(_onGaze, cancelOnError: true);

    _teleportTarget();
  }

  Future<void> _finishSession() async {
    // stop everything
    _isRunning = false;
    _gazeSub?.cancel();
    await EyeDIDService().stop();
    _stopwatch.stop();

    takentime = _stopwatch.elapsed;
    lastplayed = 'gamelight';

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/Result');
  }

  // ── build ───────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(children: [
        // background
        Positioned.fill(child: Container(color: Colors.grey[200])),

        // start button
        if (!_isRunning)
          Center(
            child: ElevatedButton(
              onPressed: _startGame,
              child: const Text('Start'),
            ),
          ),

        // gameplay visuals
        if (_isRunning) ...[
          // hidden target to find
          Positioned(
            left: _targetPos.dx,
            top: _targetPos.dy,
            child: Image.asset(
              'assets/images/creeper.png',
              width: _dotSize,
              height: _dotSize,
            ),
          ),

          // dark overlay with spotlight on gaze
          CustomPaint(
            size: _screenSize,
            painter: _SpotlightPainter(
              center: _gazePos + Offset(_dotSize / 2, _dotSize / 2),
              radius: 200,
            ),
          ),

          // gaze cursor
          Positioned(
            left: _gazePos.dx + (_dotSize / 2) - (20 / 2),
            top: _gazePos.dy + (_dotSize / 2) - (20 / 2),
            child: Image.asset(
              'assets/images/crosshair.png',
              width: 20,
              height: 20,
            ),
          ),
        ],
      ]),
    );
  }

  // ── dispose ─────────────────────────────────────────────────────────
  @override
  void dispose() {
    _gazeSub?.cancel();
    EyeDIDService().stop();
    _gazeCtrl.dispose();
    super.dispose();
  }
}

// ── spotlight painter ────────────────────────────────────────────────
class _SpotlightPainter extends CustomPainter {
  final Offset center;
  final double radius;
  _SpotlightPainter({required this.center, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: .9);
    final outer = Rect.fromLTWH(0, 0, size.width, size.height);
    final hole = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final path = Path()
      ..addRect(outer)
      ..addPath(hole, Offset.zero)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter old) =>
      old.center != center || old.radius != radius;
}
