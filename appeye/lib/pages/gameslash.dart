// lib/pages/gameslash.dart

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:eyedid_flutter/eyedid_flutter.dart';
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';

import 'global.dart';
import 'package:visionalign/services/eyedid_service.dart';   // ← singleton

// ←–––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––
// Change **only** this constant to your own asset path:
const String _backgroundAsset = 'assets/images/slashgamebg.png';
// ←–––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––

class Gameslash extends StatefulWidget {
  const Gameslash({Key? key}) : super(key: key);

  @override
  _GameslashState createState() => _GameslashState();
}

class _GameslashState extends State<Gameslash> with TickerProviderStateMixin {
  // ── re-use the singleton plugin ─────────────────────────────────────
  final EyedidFlutter _plugin = EyeDIDService().plugin;
  StreamSubscription<dynamic>? _gazeSub;

  // ── raw gaze & smoothing ────────────────────────────────────────────
  double _rawX = 0.0, _rawY = 0.0;
  double _prevRawX = 0.0, _prevRawY = 0.0;
  Offset _gazePos = Offset.zero;
  late AnimationController _gazeCtrl;
  late Animation<Offset> _gazeAnim;

  // ── game state ──────────────────────────────────────────────────────
  static const double _maxHealth = 2000.0;
  double _health = _maxHealth;

  Size _screenSize = Size.zero;
  final double _dotSize = 200.0;
  bool _isRunning = false;

  // stopwatch
  late final Stopwatch _stopwatch;

  // slash-puff effect
  static const double _slashVelocityThreshold = 40.0; // px / frame
  static const Duration _puffDuration = Duration(milliseconds: 200);
  final List<Offset> _puffs = [];

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch();
    _gazeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );
    _gazeAnim = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_gazeCtrl)
      ..addListener(() => setState(() {}));
  }

  void _onGaze(dynamic evt) {
    if (!_isRunning) return;
    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    _prevRawX = _rawX;
    _prevRawY = _rawY;
    _rawX = info.gazeInfo.gaze.x.toDouble();
    _rawY = info.gazeInfo.gaze.y.toDouble();

    final newPos = Offset(_rawX - _dotSize / 2, _rawY - _dotSize / 2);
    _gazeAnim = Tween<Offset>(begin: _gazePos, end: newPos)
        .animate(_gazeCtrl);
    _gazeCtrl..reset()..forward();
    _gazePos = newPos;

    final vx = _rawX - _prevRawX, vy = _rawY - _prevRawY;
    final velocity = sqrt(vx * vx + vy * vy);
    _health = max(0.0, _health - velocity * 0.1);

    if (velocity > _slashVelocityThreshold) {
      final puffPos = Offset(_rawX - _dotSize / 2, _rawY - _dotSize / 2);
      setState(() => _puffs.add(puffPos));
      Future.delayed(_puffDuration, () {
        if (!mounted) return;
        setState(() => _puffs.remove(puffPos));
      });
    }

    if (_health <= 0) _gameOver();
  }

  Future<void> _startGame() async {
    _screenSize = MediaQuery.of(context).size;
    setState(() {
      _health = _maxHealth;
      _isRunning = true;
      _gazePos = Offset(
        (_screenSize.width - _dotSize) / 2,
        (_screenSize.height - _dotSize) / 2,
      );
    });
    _stopwatch..reset()..start();
    await EyeDIDService().start();
    _gazeSub?.cancel();
    _gazeSub =
        _plugin.getTrackingEvent().listen(_onGaze, cancelOnError: true);
  }

  Future<void> _gameOver() async {
    await EyeDIDService().stop();
    _gazeSub?.cancel();
    _stopwatch.stop();
    takentime = _stopwatch.elapsed;
    lastplayed = 'gameslash';
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/Result');
  }

  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;
    final healthPct = (_health / _maxHealth).clamp(0.0, 1.0);

    return Scaffold(
      body: CustomPaint(
        foregroundPainter: _puffs.isNotEmpty
            ? _PuffPainter(points: _puffs, radius: _dotSize / 2)
            : null,
        child: Stack(
          children: [
            // ← your customizable background here
            Positioned.fill(
              child: Image.asset(
                _backgroundAsset,
                fit: BoxFit.cover,
              ),
            ),

            // health text
            if (_isRunning)
              Positioned(
                top: 40,
                left: 20,
                child: Text(
                  'Health: ${_health.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),

            // fixed enemy in centre
            if (_isRunning)
              Positioned(
                left: (_screenSize.width - 300) / 2,
                top: (_screenSize.height - 300) / 2,
                child: Image.asset(
                  'assets/images/creeper.png',
                  width: 300,
                  height: 300,
                  fit: BoxFit.contain,
                ),
              ),

            // gaze sword
            if (_isRunning)
              Positioned(
                left: _gazePos.dx,
                top: _gazePos.dy,
                child: Image.asset(
                  'assets/images/sword.png',
                  width: _dotSize,
                  height: _dotSize,
                  fit: BoxFit.cover,
                ),
              ),

            // start button
            if (!_isRunning)
              Center(
                child: ElevatedButton(
                  onPressed: _startGame,
                  child: const Text('Start'),
                ),
              ),

            // health bar
            if (_isRunning)
              Positioned(
                left: 20,
                right: 20,
                bottom: 40,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: healthPct,
                    minHeight: 12,
                    backgroundColor: Colors.red[200],
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.green),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _gazeSub?.cancel();
    EyeDIDService().stop();
    _gazeCtrl.dispose();
    super.dispose();
  }
}

class _PuffPainter extends CustomPainter {
  final List<Offset> points;
  final double radius;
  _PuffPainter({required this.points, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withValues(alpha: .5)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius);
    for (final p in points) {
      canvas.drawCircle(p + Offset(radius, radius), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PuffPainter old) =>
      old.points != points;
}
