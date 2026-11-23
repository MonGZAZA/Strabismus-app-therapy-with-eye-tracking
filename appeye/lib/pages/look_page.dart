import 'dart:async';
import 'dart:math';
import 'global.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:visionalign/models/attempt.dart';
import 'package:flutter/services.dart'; // for HapticFeedback
import 'package:eyedid_flutter/eyedid_flutter.dart';
import 'package:eyedid_flutter/events/eyedid_flutter_metrics.dart';
import 'package:visionalign/config/env.dart';
import 'package:visionalign/services/eyedid_service.dart';

enum Direction { up, down, left, right }

class LookPage extends StatefulWidget {
  const LookPage({Key? key}) : super(key: key);
  @override
  State<LookPage> createState() => _LookPageState();
}

class _LookPageState extends State<LookPage> {
  final EyedidFlutter _plugin = EyeDIDService().plugin;

  // Gaze tracking subscription
  StreamSubscription? _sub;
  double _accuracy = 0.0;
  Size _screenSize = Size.zero;

  // Trial control state
  int _trialIndex = 0;
  static const int _totalTrials = 5;
  Direction? _currentDir;
  bool _isRunning = false;

  // -------- average-accuracy (across all trials) --------
  double _avgAccuracySum = 0.0;
  int _avgAccuracyCount = 0;
  Timer? _avgAccuracyTimer;
  double _overallAvg = 0.0; // final result passed to /Result

  @override
  void initState() {
    super.initState();
    _initTracker(); // initialize tracker on page load
  }

  @override
  void dispose() {
    _avgAccuracyTimer?.cancel();
    _stopTracker();
    super.dispose();
  }

  /// Initializes the camera and gaze tracker. Returns true on success.
  Future<bool> _initTracker() async {
    try {
      if (!EyeDIDService().isInitialised) {
        final ok = await EyeDIDService().init(
          licenseKey: AppEnv.eyedidLicenseKey,
        );
        if (!ok) return false;
      }

      await EyeDIDService().start();
      await _sub?.cancel();
      _sub = _plugin.getTrackingEvent().listen(_onGaze);
      return true;
    } catch (e) {
      debugPrint('Tracker init error: $e');
      return false;
    }
  }

  /// Stops and cancels any existing tracker
  Future<void> _stopTracker() async {
    try {
      await _sub?.cancel();
      _sub = null;
      await EyeDIDService().stop();
    } catch (e) {
      debugPrint('Tracker stop error: $e');
    }
  }

  /// Gaze callback calculates percentage in target direction
  void _onGaze(dynamic evt) {
    if (!_isRunning || _currentDir == null) return;
    final info = MetricsInfo(evt);
    if (info.gazeInfo.trackingState != TrackingState.success) return;

    final x = info.gazeInfo.gaze.x;
    final y = info.gazeInfo.gaze.y;
    final w = _screenSize.width;
    final h = _screenSize.height;

    double pct;
    switch (_currentDir!) {
      case Direction.up:
        pct = ((h - y) / h) * 100;
        break;
      case Direction.down:
        pct = (y / h) * 100;
        break;
      case Direction.left:
        pct = ((w - x) / w) * 100;
        break;
      case Direction.right:
        pct = (x / w) * 100;
        break;
    }
    pct = pct.clamp(0.0, 100.0);

    if (pct == 100.0) HapticFeedback.vibrate();
    setState(() => _accuracy = pct);
  }

  /// Handles Start button: ensures gaze tracking is started and trials reset
  Future<void> _startButtonPressed() async {
    try {
      if (!EyeDIDService().isInitialised) {
        final ok = await EyeDIDService().init(
          licenseKey: AppEnv.eyedidLicenseKey,
        );
        if (!ok) {
          throw StateError('EyeDID tracker not initialised');
        }
      }
      await EyeDIDService().start();
      await _sub?.cancel();
      _sub = _plugin.getTrackingEvent().listen(_onGaze);
    } catch (e) {
      debugPrint('Error starting gaze tracking: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to start gaze tracking.')),
      );
      return;
    }

    setState(() {
      _trialIndex = 0;
      _isRunning = false;
      _accuracy = 0.0;
      _currentDir = null;

      // reset average counters
      _avgAccuracySum = 0.0;
      _avgAccuracyCount = 0;
      _overallAvg = 0.0;
    });

    _nextTrialWithDelay();
  }

  void _nextTrialWithDelay() {
    Future.delayed(const Duration(milliseconds: 200), _startTrial);
  }

  /// Starts a single trial, picking a random direction
  Future<void> _startTrial() async {
    if (_trialIndex >= _totalTrials) {
      // all trials done: compute overall average, stop tracker, navigate
      _avgAccuracyTimer?.cancel();
      if (_avgAccuracyCount > 0) {
        _overallAvg = _avgAccuracySum / _avgAccuracyCount;
      }
      await _stopTracker();

      final box = Hive.box<Attempt>('look');
      await box.add(Attempt(_overallAvg));
      accuracy = _overallAvg;
      lastplayed = "look";
      Navigator.pushNamed(context, '/Result');

      return;
    }

    _currentDir = Direction.values[Random().nextInt(4)];
    setState(() {
      _accuracy = 0.0;
      _isRunning = true;
    });

    // wait 400 ms, then start sampling every 30 ms
    _avgAccuracyTimer?.cancel();
    Future.delayed(const Duration(milliseconds: 400), () {
      _avgAccuracyTimer = Timer.periodic(
        const Duration(milliseconds: 30),
        (_) {
          if (_isRunning) {
            _avgAccuracySum += _accuracy;
            _avgAccuracyCount++;
          }
        },
      );
    });

    // stop this trial after 10 s
    Future.delayed(const Duration(seconds: 5), () {
      _avgAccuracyTimer?.cancel(); // pause sampling until next trial’s 400 ms
      setState(() => _trialIndex++);
      _isRunning = false;
      _nextTrialWithDelay();
    });
  }

  Widget _buildArrowIcon() {
    if (_currentDir == null) return const SizedBox.shrink();
    final icon = {
      Direction.up: Icons.arrow_upward,
      Direction.down: Icons.arrow_downward,
      Direction.left: Icons.arrow_back,
      Direction.right: Icons.arrow_forward,
    }[_currentDir]!;
    return Icon(
      icon,
      size: 100,
      color: _isRunning ? Colors.deepPurpleAccent : Colors.grey,
    );
  }

  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(title: Text('Follow the arrow!')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // no "Finished" button anymore
              if (_isRunning || _trialIndex > 0)
                _buildArrowIcon()
              else
                ElevatedButton(
                  onPressed: _startButtonPressed,
                  child: const Text('Start'),
                ),

              const SizedBox(height: 40.0),

              if (_isRunning)
                Text(
                  'Accuracy: ${_accuracy.toStringAsFixed(0)} %',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),

              const SizedBox(height: 20.0),

              if (_isRunning || _trialIndex > 0)
                Text('Trial ${_trialIndex + 1} of $_totalTrials'),
            ],
          ),
        ),
      ),
    );
  }
}
