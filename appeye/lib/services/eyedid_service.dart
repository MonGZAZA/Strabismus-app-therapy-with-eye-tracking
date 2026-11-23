import 'package:eyedid_flutter/eyedid_flutter.dart';
import 'package:eyedid_flutter/gaze_tracker_options.dart';
import 'package:flutter/foundation.dart';

class EyeDIDService {
  EyeDIDService._internal();
  static final EyeDIDService _instance = EyeDIDService._internal();
  factory EyeDIDService() => _instance;

  final EyedidFlutter _plugin = EyedidFlutter();
  bool _isInitialised = false;

  bool get isInitialised => _isInitialised;

  /// Call **once only** (e.g. in `main()`)
  Future<bool> init({required String licenseKey}) async {
    if (_isInitialised) return true;
    if (licenseKey.trim().isEmpty) {
      debugPrint('EyeDIDService.init skipped: empty licenseKey');
      return false;
    }

    bool ok = await _plugin.checkCameraPermission();
    if (!ok) ok = await _plugin.requestCameraPermission();
    if (!ok) return false;

    final opts = GazeTrackerOptionsBuilder()
        .setPreset(CameraPreset.vga640x480)
        .setUseGazeFilter(true)
        .build();

    final res = await _plugin.initGazeTracker(
      licenseKey: licenseKey,
      options: opts,
    );
    if (!res.result) return false;

    _isInitialised = true;
    return true;
  }

  Future<void> start() async {
    if (!_isInitialised) {
      debugPrint('EyeDIDService.start() called before init(); skipping');
      return;
    }
    await _plugin.startTracking();
  }

  Future<void> stop() async {
    if (_isInitialised) await _plugin.stopTracking();
  }

  /// All pages access the *same* plugin through this getter
  EyedidFlutter get plugin => _plugin;
}
