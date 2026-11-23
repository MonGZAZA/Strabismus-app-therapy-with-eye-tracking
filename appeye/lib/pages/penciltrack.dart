// lib/pages/penciltrack.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:eyedid_flutter/eyedid_flutter.dart';
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';

import 'global.dart';                              // accuracy, lastplayed
import 'package:visionalign/models/attempt.dart';
import 'package:visionalign/services/eyedid_service.dart';  // singleton

class PencilTrack extends StatefulWidget {
  @override
  _PencilTrackState createState() => _PencilTrackState();
}

class _PencilTrackState extends State<PencilTrack>
    with TickerProviderStateMixin {
  // ── singleton plugin ────────────────────────────────────────────────
  final EyedidFlutter _plugin = EyeDIDService().plugin;
  StreamSubscription<dynamic>? _gazeSub;

  // ── gaze smoothing ──────────────────────────────────────────────────
  double _rawX = 0.0, _rawY = 0.0;
  Offset _gazePos = Offset.zero;
  late AnimationController _gazeCtrl;
  late Animation<Offset> _gazeAnim;

  // ── session state ───────────────────────────────────────────────────
  bool   _isRunning = false;
  Timer? _sessionTimer;
  double _accuracySum = 0.0;
  int    _accuracyCount = 0;
  static const double fullDist = 75.0, zeroDist = 300.0;

  // ── layout & visuals ────────────────────────────────────────────────
  Size   _screenSize   = Size.zero;
  Offset _targetPos    = Offset.zero;
  final  double _targetDotSize  = 50.0;
  final  double _gazeDotSize    = 60.0;
  final  double _pencilBaseSize = 400.0;

  // pencil growth
  late AnimationController _pencilCtrl;
  late Animation<double>   _pencilScale;

  // ────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    // gaze cursor smoothing
    _gazeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );
    _gazeAnim = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_gazeCtrl)
      ..addListener(() => setState(() => _gazePos = _gazeAnim.value));

    // pencil growth (7 s)
    _pencilCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    _pencilScale =
        Tween<double>(begin: 1.0, end: 3.0).animate(_pencilCtrl);
  }

  // ── gaze handler ────────────────────────────────────────────────────
  void _onGaze(dynamic evt) {
    if (!_isRunning) return;
    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    _rawX = info.gazeInfo.gaze.x.toDouble();
    _rawY = info.gazeInfo.gaze.y.toDouble();

    // a) smooth cursor
    final newPos = Offset(
      _rawX - _gazeDotSize / 2,
      _rawY - _gazeDotSize / 2,
    );
    _gazeAnim = Tween<Offset>(begin: _gazePos, end: newPos).animate(_gazeCtrl);
    _gazeCtrl..reset()..forward();

    // b) accumulate accuracy
    final dist = (_targetPos - Offset(_rawX, _rawY)).distance;
    final acc = dist <= fullDist
        ? 100.0
        : (dist < zeroDist
            ? 100.0 * ((zeroDist - dist) / (zeroDist - fullDist))
            : 0.0);
    _accuracySum   += acc;
    _accuracyCount += 1;
  }

  // ── start / finish session ──────────────────────────────────────────
  Future<void> _startSession() async {
    _screenSize = MediaQuery.of(context).size;
    _targetPos = Offset(
      _screenSize.width  / 2 - _targetDotSize / 2,
      _screenSize.height / 2 - _targetDotSize / 2,
    );

    setState(() {
      _accuracySum   = 0.0;
      _accuracyCount = 0;
      _isRunning     = true;
      _gazePos       = _targetPos;
    });

    // kick-off pencil animation
    _pencilCtrl..reset()..forward();

    // begin streaming
    await EyeDIDService().start();
    _gazeSub?.cancel();
    _gazeSub = _plugin.getTrackingEvent().listen(_onGaze, cancelOnError: true);

    // stop after 7 s
    _sessionTimer?.cancel();
    _sessionTimer = Timer(const Duration(seconds: 7), _finishSession);
  }

  Future<void> _finishSession() async {
    // compute average
    final avg = _accuracyCount > 0 ? _accuracySum / _accuracyCount : 0.0;
    accuracy = avg;

    // persist & navigate
    final box = Hive.box<Attempt>('pencil');
    await box.add(Attempt(avg));

    await EyeDIDService().stop();
    lastplayed = 'pencil';

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/Result');
  }

  // ── build ───────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;
    return Scaffold(
      body: Stack(children: [
        // target (invisible helper)
        if (_isRunning)
          Positioned(
            left: _targetPos.dx,
            top:  _targetPos.dy,
            child: SizedBox(
              width:  _targetDotSize,
              height: _targetDotSize,
            ),
          ),

        // pencil growing
        if (_isRunning)
          Center(
            child: ScaleTransition(
              scale: _pencilScale,
              child: Image.asset(
                'assets/images/pencil.jpg',
                width:  _pencilBaseSize,
                height: _pencilBaseSize,
              ),
            ),
          ),

        // gaze cursor
        if (_isRunning)
          Positioned(
            left: _gazePos.dx,
            top:  _gazePos.dy,
            child: Container(
              width: _gazeDotSize,
              height: _gazeDotSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.grey.withAlpha(80),
                  width: 4,
                ),
              ),
            ),
          ),

        // start button
        if (!_isRunning)
          Center(
            child: ElevatedButton(
              onPressed: _startSession,
              child: const Text('Start'),
            ),
          ),
      ]),
    );
  }

  // ── dispose ─────────────────────────────────────────────────────────
  @override
  void dispose() {
    _sessionTimer?.cancel();
    _gazeSub?.cancel();
    EyeDIDService().stop();
    _gazeCtrl.dispose();
    _pencilCtrl.dispose();
    super.dispose();
  }
}
