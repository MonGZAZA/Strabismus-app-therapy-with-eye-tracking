import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:visionalign/models/attempt.dart';
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';
import 'package:visionalign/services/eyedid_service.dart';
import 'global.dart';   // contains `accuracy`, `lastplayed` etc.

class PursuitTrack extends StatefulWidget {
  const PursuitTrack({Key? key}) : super(key: key);
  @override
  State<PursuitTrack> createState() => _PursuitTrackState();
}

class _PursuitTrackState extends State<PursuitTrack>
    with TickerProviderStateMixin {
  // --------------------------------------------------------------------------
  // shared SDK objects
  // --------------------------------------------------------------------------
  final _plugin = EyeDIDService().plugin;
  StreamSubscription<dynamic>? _sub;

  // --------------------------------------------------------------------------
  // gaze smoothing
  // --------------------------------------------------------------------------
  late final AnimationController _gazeCtrl;
  late Animation<Offset> _gazeAnim;
  Offset _gazePos = Offset.zero;
  double _rawX = 0, _rawY = 0;

  // --------------------------------------------------------------------------
  // pursuit dot animation
  // --------------------------------------------------------------------------
  late final AnimationController _dotCtrl;
  late Animation<Offset> _dotAnim;
  Offset _currentPos = Offset.zero, _targetPos = Offset.zero;
  bool _running = false;
  int  _segmentCount = 0;

  // --------------------------------------------------------------------------
  // parameters / constants
  // --------------------------------------------------------------------------
  static const int    _segmentsTotal = 10;
  static const double _dotSize  = 29.0;
  static const double _speedPxS = 400.0;
  static const double _margin   = 30.0;
  static const double _fullDist = 100.0, _zeroDist = 400.0;

  // --------------------------------------------------------------------------
  // accuracy accumulation
  // --------------------------------------------------------------------------
  double _accSum = 0;
  int    _accCnt = 0;

  // --------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();

    _dotCtrl = AnimationController(vsync: this)
      ..addStatusListener(_onSegmentDone);
    _dotAnim = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_dotCtrl);

    _gazeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 50));
    _gazeAnim = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_gazeCtrl)
      ..addListener(() => setState(() {}));
  }

  // --------------------------------------------------------------------------
  // start / stop tracking
  // --------------------------------------------------------------------------
  Future<void> _startTracking() async {
    await EyeDIDService().start();
    _sub = _plugin.getTrackingEvent().listen(_onGaze);
  }

  Future<void> _stopTracking() async {
    await _sub?.cancel();
    await EyeDIDService().stop();
  }

  // --------------------------------------------------------------------------
  // gaze callback
  // --------------------------------------------------------------------------
  void _onGaze(dynamic evt) {
    if (!_running) return;

    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    _rawX = info.gazeInfo.gaze.x;
    _rawY = info.gazeInfo.gaze.y;

    // smooth marker
    final newPos = Offset(_rawX - _dotSize / 2, _rawY - _dotSize / 2);
    _gazeAnim =
        Tween<Offset>(begin: _gazePos, end: newPos).animate(_gazeCtrl);
    _gazeCtrl
      ..reset()
      ..forward();
    _gazePos = newPos;

    // accumulate accuracy
    final dist = (_targetPos - Offset(_rawX, _rawY)).distance;
    final acc  = dist <= _fullDist
        ? 100
        : dist < _zeroDist
            ? 100 * ((_zeroDist - dist) / (_zeroDist - _fullDist))
            : 0;
    _accSum += acc;
    _accCnt++;
  }

  // --------------------------------------------------------------------------
  // pursuit logic
  // --------------------------------------------------------------------------
  void _onSegmentDone(AnimationStatus s) async {
    if (s != AnimationStatus.completed) return;

    if (_segmentCount < _segmentsTotal - 1) {
      _segmentCount++;
      _currentPos = _targetPos;
      await Future.delayed(const Duration(milliseconds: 300));
      _setNextTarget();
    } else {
      // finished session
      final avg = _accCnt > 0 ? _accSum / _accCnt : 0.0;
      accuracy = avg;
      final box = Hive.box<Attempt>('pursuit');
      await box.add(Attempt(avg));

      await _stopTracking();
      lastplayed = 'pursuit';
      if (mounted) Navigator.pushReplacementNamed(context, '/Result');
    }
  }

  void _setNextTarget() {
    final sz = MediaQuery.of(context).size;
    final rect = Rect.fromLTWH(
      _margin,
      _margin,
      sz.width  - 2 * _margin - _dotSize,
      sz.height - 2 * _margin - _dotSize,
    );

    _targetPos = Offset(
      rect.left + Random().nextDouble() * rect.width,
      rect.top  + Random().nextDouble() * rect.height,
    );

    final dist    = (_targetPos - _currentPos).distance;
    final millis  = (dist / _speedPxS * 1000).round();
    _dotCtrl.duration = Duration(milliseconds: millis);
    _dotAnim = Tween<Offset>(begin: _currentPos, end: _targetPos)
        .animate(_dotCtrl);

    _dotCtrl
      ..reset()
      ..forward();
  }

  void _startSession() {
    setState(() {
      final sz = MediaQuery.of(context).size;
      _currentPos   = Offset((sz.width - _dotSize) / 2,
                             (sz.height - _dotSize) / 2);
      _targetPos    = _currentPos;
      _gazePos      = _currentPos;
      _segmentCount = 0;
      _accSum = 0; _accCnt = 0;
      _running = true;
    });

    _startTracking();
    Future.delayed(const Duration(milliseconds: 300), _setNextTarget);
  }

  // --------------------------------------------------------------------------
  // UI
  // --------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // background
          Positioned.fill(
            child: Image.asset('assets/images/bg3.png', fit: BoxFit.cover),
          ),

          // start button
          if (!_running)
            Center(
              child: ElevatedButton(
                onPressed: _startSession,
                child: const Text('Start'),
              ),
            ),

          // moving red target
          if (_running)
            AnimatedBuilder(
              animation: _dotAnim,
              builder: (_, child) => Positioned(
                left: _dotAnim.value.dx,
                top : _dotAnim.value.dy,
                child: child!,
              ),
              child: Container(
                width: _dotSize,
                height: _dotSize,
                decoration: const BoxDecoration(
                  color: Colors.red, shape: BoxShape.circle),
              ),
            ),

          // gaze ring
          if (_running)
            Positioned(
              left: _gazePos.dx,
              top : _gazePos.dy,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: Colors.grey.withAlpha(80), width: 4),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // teardown
  // --------------------------------------------------------------------------
  @override
  void dispose() {
    _gazeCtrl.dispose();
    _dotCtrl.dispose();
    _stopTracking();          // ignore await (widget disposed)
    super.dispose();
  }
}
