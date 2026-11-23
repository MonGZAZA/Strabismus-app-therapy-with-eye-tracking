// lib/pages/saccadiatrack.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:visionalign/models/attempt.dart';
import 'package:eyedid_flutter/eyedid_flutter.dart';
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';
import 'global.dart';
import 'package:visionalign/services/eyedid_service.dart';   // <-- singleton

class SaccadiaTrack extends StatefulWidget {
  @override
  _SaccadiaTrackState createState() => _SaccadiaTrackState();
}

class _SaccadiaTrackState extends State<SaccadiaTrack>
    with TickerProviderStateMixin {
  // ── animation state ──────────────────────────────────────────────────
  late AnimationController _controller;          // moves the red dot
  Animation<double>?        _animation;
  bool   _dotVisible     = false;
  bool   _showFinishBtn  = false;
  bool   _sessionStarted = false;

  // dot geometry
  static const double _dotSize = 29.0;
  static const double _margin  = 16.0;

  // will be set at runtime
  double _startX = 0, _endX = 0;

  // ── Eye-tracking objects (use singleton plugin) ─────────────────────
  final EyedidFlutter _plugin = EyeDIDService().plugin;
  StreamSubscription<dynamic>? _gazeSub;

  // gaze-ring smoothing (50 ms tween)
  late AnimationController _gazeCtrl;
  late Animation<Offset>   _gazeAnim;
  Offset _gazePos = Offset.zero;

  // accuracy accumulation
  double _accSum = 0.0;
  int    _accCnt = 0;
  static const double _fullDist = 100.0, _zeroDist = 400.0;

  @override
  void initState() {
    super.initState();

    // 1) red-dot movement (5 s)
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 5));

    // 2) gaze-ring smoothing
    _gazeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );
  }

  // ── start the whole session ─────────────────────────────────────────
  Future<void> _startSession() async {
    if (_sessionStarted) return;
    _sessionStarted = true;

    // a) small delay before showing the dot
    await Future.delayed(const Duration(milliseconds: 200));

    // b) (re-)start streaming gaze
    await EyeDIDService().start();
    _gazeSub =
        _plugin.getTrackingEvent().listen(_onGazeEvent, cancelOnError: true);

    // c) calculate start/end x-positions
    final w = MediaQuery.of(context).size.width;
    _startX = (w - _dotSize) / 2;
    _endX   = (Random().nextBool())
        ? w - _dotSize - _margin
        : _margin;

    // d) create tween
    _animation = Tween<double>(begin: _startX, end: _endX).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );

    setState(() => _dotVisible = true);

    // e) run animation
    _controller.forward(from: 0).whenComplete(() async {
      await Future.delayed(const Duration(milliseconds: 400));
      setState(() {
        _dotVisible    = false;
        _showFinishBtn = true;
      });

      await EyeDIDService().stop();
      final avg = _accCnt > 0 ? _accSum / _accCnt : 0.0;
      accuracy  = avg;
      debugPrint('Saccade avg accuracy = ${avg.toStringAsFixed(1)} %');
    });
  }

  // ── gaze callback ───────────────────────────────────────────────────
  void _onGazeEvent(dynamic evt) {
    if (!_dotVisible || _animation == null) return;

    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    final double gx = info.gazeInfo.gaze.x.toDouble();
    final double gy = info.gazeInfo.gaze.y.toDouble();

    // smooth gaze-ring
    final newPos = Offset(gx - 20, gy - 20);
    _gazeAnim = Tween<Offset>(begin: _gazePos, end: newPos).animate(_gazeCtrl)
      ..addListener(() => setState(() => _gazePos = _gazeAnim.value));
    _gazeCtrl
      ..reset()
      ..forward();

    // Euclidean distance from gaze to moving dot
    final dotCX = _animation!.value + _dotSize / 2;
    final dotCY = MediaQuery.of(context).size.height / 2;
    final dx = dotCX - gx;
    final dy = dotCY - gy;
    final dist = sqrt(dx * dx + dy * dy);

    final double acc = dist <= _fullDist
        ? 100.0
        : (dist < _zeroDist
            ? 100.0 * ((_zeroDist - dist) / (_zeroDist - _fullDist))
            : 0.0);
    _accSum += acc;
    _accCnt++;
  }

  // ── dispose ─────────────────────────────────────────────────────────
  @override
  void dispose() {
    _gazeSub?.cancel();
    EyeDIDService().stop();
    _gazeCtrl.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ── UI ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // background
          Positioned.fill(
            child: Image.asset('assets/images/bg3.png', fit: BoxFit.cover),
          ),

          // moving red dot
          if (_dotVisible && _animation != null)
            AnimatedBuilder(
              animation: _animation!,
              builder: (_, child) => Positioned(
                top: MediaQuery.of(context).size.height / 2 - _dotSize / 2,
                left: _animation!.value,
                child: child!,
              ),
              child: Container(
                width: _dotSize,
                height: _dotSize,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),

          // gaze ring
          if (_dotVisible)
            Positioned(
              left: _gazePos.dx,
              top:  _gazePos.dy,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.grey.withAlpha(80),
                    width: 4.0,        // <-- double literal
                  ),
                ),
              ),
            ),

          // centre buttons
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_sessionStarted && !_showFinishBtn)
                  ElevatedButton(
                    onPressed: _startSession,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8FC5BF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 80, vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text('Start'),
                  ),
                if (_showFinishBtn)
                  ElevatedButton(
                    onPressed: () async {
                      final box = Hive.box<Attempt>('saccadic');
                      await box.add(Attempt(accuracy));
                      lastplayed = 'saccadic';
                      Navigator.pushNamed(context, '/Result');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8FC5BF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 80, vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text('Finished!!!'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
