// lib/pages/gamepursuit.dart
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:eyedid_flutter/eyedid_flutter.dart';
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';

import 'global.dart';                       // holds accuracy & score
import 'package:visionalign/services/eyedid_service.dart'; // ← singleton

class Gamepursuit extends StatefulWidget {
  @override
  _GamepursuitState createState() => _GamepursuitState();
}

class _GamepursuitState extends State<Gamepursuit>
    with TickerProviderStateMixin {
  // ── singleton plugin ────────────────────────────────────────────────
  final EyedidFlutter _plugin = EyeDIDService().plugin;
  StreamSubscription<dynamic>? _gazeSub;

  // ── gaze coords & smoothing ─────────────────────────────────────────
  double _rawX = 0.0, _rawY = 0.0;
  Offset  _gazePos = Offset.zero;
  late AnimationController _gazeCtrl;
  late Animation<Offset>   _gazeAnim;

  // ── pursuit dot animation ───────────────────────────────────────────
  late AnimationController _controller;
  late Animation<Offset>   _pursuitAnim;
  Offset _currentPos = Offset.zero, _targetPos = Offset.zero;
  int    _animationCount = 0;
  bool   _isRunning = false, _sessionFinished = false;

  // ── accuracy & score ────────────────────────────────────────────────
  double _accuracySum  = 0.0;
  int    _accuracyCnt  = 0;
  double _scoreSum     = 0.0;

  // thresholds
  static const double fullDist  = 50.0;
  static const double zeroDist  = 300.0;
  static const double maxPts    = 100.0;
  static const double minPts    = 20.0;

  // layout
  Size   _screenSize = Size.zero;
  final double _dotSize = 60.0;
  final double _speed   = 400.0;
  final double margin   = 30.0;
  static const int totalMoves = 10;

  // ────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    // pursuit dot
    _controller = AnimationController(vsync: this);
    _pursuitAnim =
        Tween<Offset>(begin: Offset.zero, end: Offset.zero).animate(_controller);
    _controller.addStatusListener(_onPursuitComplete);

    // gaze cursor smoothing
    _gazeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );
    _gazeAnim = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_gazeCtrl)
      ..addListener(() => setState(() {}));
  }

  // ── gaze callback ───────────────────────────────────────────────────
  void _onGaze(dynamic evt) {
    if (!_isRunning) return;
    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    _rawX = info.gazeInfo.gaze.x.toDouble();
    _rawY = info.gazeInfo.gaze.y.toDouble();

    // smooth dot
    final newPos = Offset(_rawX - _dotSize / 2, _rawY - _dotSize / 2);
    _gazeAnim = Tween<Offset>(begin: _gazePos, end: newPos).animate(_gazeCtrl);
    _gazeCtrl..reset()..forward();
    _gazePos = newPos;

    // distance from gaze to moving dot
    final dist = (_targetPos - Offset(_rawX, _rawY)).distance;

    // accuracy (0-100)
    final acc = dist <= fullDist
        ? 100.0
        : (dist < zeroDist
            ? 100.0 * ((zeroDist - dist) / (zeroDist - fullDist))
            : 0.0);
    _accuracySum += acc;
    _accuracyCnt++;

    // frame score
    _scoreSum += _mapDistToScore(dist);
  }

  double _mapDistToScore(double d) {
    if (d <= fullDist) return maxPts;
    if (d >= zeroDist) return minPts;
    final t = (d - fullDist) / (zeroDist - fullDist);
    return maxPts + (minPts - maxPts) * t;
  }

  // ── pursuit segment finished ───────────────────────────────────────
  Future<void> _onPursuitComplete(AnimationStatus s) async {
    if (s != AnimationStatus.completed) return;

    if (_animationCount < totalMoves - 1) {
      _animationCount++;
      _currentPos = _targetPos;
      Future.delayed(const Duration(milliseconds: 300), _startNextMove);
    } else {
      // session finished
      accuracy = _accuracyCnt > 0 ? _accuracySum / _accuracyCnt : 0.0;
      score    = _scoreSum;
      await EyeDIDService().stop();
      _gazeSub?.cancel();
      lastplayed = 'gamepursuit';
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/Result');
    }
  }

  // ── helpers ─────────────────────────────────────────────────────────
  void _startNextMove() {
    final rect = Rect.fromLTWH(
      margin,
      margin,
      _screenSize.width  - 2 * margin - _dotSize,
      _screenSize.height - 2 * margin - _dotSize,
    );
    _targetPos = Offset(
      rect.left + Random().nextDouble() * rect.width,
      rect.top  + Random().nextDouble() * rect.height,
    );

    final dist = (_targetPos - _currentPos).distance;
    _controller.duration =
        Duration(milliseconds: (dist / _speed * 1000).round());
    _pursuitAnim =
        Tween<Offset>(begin: _currentPos, end: _targetPos).animate(_controller);

    _controller..reset()..forward();
  }

  Future<void> _startGame() async {
    _screenSize = MediaQuery.of(context).size;

    setState(() {
      _accuracySum   = 0.0;
      _accuracyCnt   = 0;
      _scoreSum      = 0.0;
      _animationCount= 0;
      _currentPos    = Offset(
        (_screenSize.width  - _dotSize) / 2,
        (_screenSize.height - _dotSize) / 2,
      );
      _targetPos     = _currentPos;
      _gazePos       = _currentPos;
      _isRunning     = true;
      _sessionFinished = false;
    });

    // start streaming
    await EyeDIDService().start();
    _gazeSub?.cancel();
    _gazeSub = _plugin.getTrackingEvent().listen(_onGaze, cancelOnError: true);

    Future.delayed(const Duration(milliseconds: 300), _startNextMove);
  }

  // ── build ───────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;
    final progress = _isRunning
        ? ((_animationCount + _controller.value) / totalMoves).clamp(0.0, 1.0)
        : (_sessionFinished ? 1.0 : 0.0);

    return Scaffold(
      body: Stack(children: [
        // background
        Positioned.fill(child: Container(color: Colors.grey[200])),

        // live score
        if (_isRunning)
          Positioned(
            top: 40, left: 20,
            child: Text(
              'Score: ${_scoreSum.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),

        // moving target
        if (_isRunning)
          AnimatedBuilder(
            animation: _pursuitAnim,
            builder: (_, child) => Positioned(
              left: _pursuitAnim.value.dx,
              top:  _pursuitAnim.value.dy,
              child: child!,
            ),
            child: Image.asset(
              'assets/images/creeper.png',
              width: 150,
              height: 150,
            ),
          ),

        // gaze cursor
        if (_isRunning)
          Positioned(
            left: _gazePos.dx,
            top:  _gazePos.dy,
            child: Image.asset(
              'assets/images/crosshair.png',
              width: _dotSize,
              height: _dotSize,
            ),
          ),

        // start button
        if (!_isRunning && !_sessionFinished)
          Center(
            child: ElevatedButton(
              onPressed: _startGame,
              child: const Text('Start'),
            ),
          ),

        // progress bar
        Positioned(
          left: 0, right: 0, bottom: 40,
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.grey[300],
            valueColor:
                const AlwaysStoppedAnimation<Color>(Color(0xFF8FC5BF)),
          ),
        ),
      ]),
    );
  }

  // ── dispose ─────────────────────────────────────────────────────────
  @override
  void dispose() {
    _gazeCtrl.dispose();
    _controller.dispose();
    _gazeSub?.cancel();
    EyeDIDService().stop();
    super.dispose();
  }
}
