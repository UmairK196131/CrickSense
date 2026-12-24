/// Where the app finds the CrickSense backend.
///
/// The address is NOT hard-coded for production. Pass it when running:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
///
/// Default: 10.0.2.2 is how the Android emulator reaches "localhost" on the
/// development computer, so `uvicorn ... --port 8000` works with no changes.
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(minutes: 10);

  /// Keep in sync with CRICKSENSE_MAX_VIDEO_SIZE_MB on the server.
  static const int maxVideoSizeMb = 200;

  static String url(String path) => '$baseUrl$path';
}
