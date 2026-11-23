var eyetype = 'x';
var eyeside = 'x';
var lastplayed = 't';
var pd = '1';

int dayrecord=0;

double accuracy = 0.0;
double score = 0.0;
Duration takentime= Duration.zero;


String globalName = '';
String globalSurname = '';
DateTime? globalDOB;
String? globalGender;
String? globalStatus;


/// After a 9‐point calibration, these fields hold the
/// affine coefficients (a,b,c,d,e,f) for mapping raw gaze → screen.
/// Usage:  screenX = a*rawX + b*rawY + e
///         screenY = c*rawX + d*rawY + f
class CalibrationData {
  /// Have we run a full 9‐point calibration?
  static bool isCalibrated = false;

  /// Affine coefficients:
  ///   [ a  b ]
  ///   [ c  d ]
  /// plus translation [ e ; f ].
  static double a = 1.0;
  static double b = 0.0;
  static double c = 0.0;
  static double d = 1.0;
  static double e = 0.0;
  static double f = 0.0;

  /// (Optional) if you still want to store a 1‐point offset,
  /// you can keep dx/dy—but they’re not used by 9‐point.
  static bool isOnePointCalibrated = false;
  static double dx = 0.0;
  static double dy = 0.0;

  /// If you want to support “1‐point” calibration as well,
  /// keep this method. Otherwise you can remove it.
  static void setOffset(
    double rawAvgX,
    double rawAvgY,
    double trueX,
    double trueY,
  ) {
    dx = rawAvgX - trueX;
    dy = rawAvgY - trueY;
    isOnePointCalibrated = true;
  }

  /// Call this after computing [a,b,c,d,e,f] from a 9‐point fit.
  static void setAffine(List<double> params) {
    // params must have length 6: [a,b,c,d,e,f]
    if (params.length == 6) {
      a = params[0];
      b = params[1];
      c = params[2];
      d = params[3];
      e = params[4];
      f = params[5];
      isCalibrated = true;
    }
  }
}
