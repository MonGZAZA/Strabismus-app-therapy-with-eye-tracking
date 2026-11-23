class AppEnv {
  AppEnv._();

  static const String eyedidLicenseKey =
      String.fromEnvironment('EYEDID_LICENSE_KEY', defaultValue: '');

  static const String firebaseIosApiKey =
      String.fromEnvironment('FIREBASE_IOS_API_KEY', defaultValue: '');
  static const String firebaseIosAppId =
      String.fromEnvironment('FIREBASE_IOS_APP_ID', defaultValue: '');
  static const String firebaseMessagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID', defaultValue: '');
  static const String firebaseProjectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: '');
  static const String firebaseStorageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET', defaultValue: '');
  static const String firebaseIosBundleId =
      String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID', defaultValue: '');

  static void assertFirebaseIosConfigured() {
    final missing = <String>[
      if (firebaseIosApiKey.isEmpty) 'FIREBASE_IOS_API_KEY',
      if (firebaseIosAppId.isEmpty) 'FIREBASE_IOS_APP_ID',
      if (firebaseMessagingSenderId.isEmpty) 'FIREBASE_MESSAGING_SENDER_ID',
      if (firebaseProjectId.isEmpty) 'FIREBASE_PROJECT_ID',
      if (firebaseStorageBucket.isEmpty) 'FIREBASE_STORAGE_BUCKET',
      if (firebaseIosBundleId.isEmpty) 'FIREBASE_IOS_BUNDLE_ID',
    ];
    if (missing.isNotEmpty) {
      throw StateError(
        'Missing Firebase iOS configuration (${missing.join(', ')}). '
        'Run Flutter with --dart-define-from-file=.env.json',
      );
    }
  }
}
