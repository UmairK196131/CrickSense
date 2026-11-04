class AppConstants {
  static const String appName = 'CrickSense';
  static const String appTagline = 'AI Bowling Performance & Ball Tracking';
  
  // Backend API Configuration
  // Toggle this to false when connecting to local or remote FastAPI backend
  static const bool useMockData = true;
  static const String apiBaseUrl = 'http://10.0.2.2:8000/api/v1'; // 10.0.2.2 for Android emulator, 127.0.0.1 for local/iOS
  
  // ICC Standard Dimensions (Meters)
  static const double pitchLengthMeters = 20.12; // 22 yards
  static const double pitchWidthMeters = 3.05;  // 10 feet
  static const double poppingCreaseDist = 1.22;  // 4 feet
  static const double stumpsWidthMeters = 0.2286;// 9 inches
  
  // Length Classifications Bounds (from batting stumps)
  static const double yorkerMax = 2.0;
  static const double fullMax = 4.0;
  static const double goodLengthMax = 6.5;
  static const double shortMax = 8.5;
}
