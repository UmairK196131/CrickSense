import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';
import '../models/session.dart';
import '../models/delivery.dart';
import '../services/api_service.dart';
import '../services/mock_data.dart';

class SessionProvider extends ChangeNotifier {
  final ApiService _apiService;

  final UserProfile _user = MockData.defaultUser;
  List<BowlingSession> _sessions = [];
  BowlingSession? _currentSession;
  bool _isLoading = false;
  String? _errorMessage;

  // Upload state
  bool _isUploading = false;
  double _uploadProgress = 0.0;
  String _uploadStatusMessage = '';

  SessionProvider({ApiService? apiService})
      : _apiService = apiService ?? ApiService() {
    loadInitialData();
  }

  UserProfile get user => _user;
  List<BowlingSession> get sessions => _sessions;
  BowlingSession? get currentSession => _currentSession;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isUploading => _isUploading;
  double get uploadProgress => _uploadProgress;
  String get uploadStatusMessage => _uploadStatusMessage;

  // Aggregated Overall Stats for Home Dashboard
  int get totalLifetimeBalls => _sessions.fold(0, (sum, s) => sum + s.totalDeliveries);
  double get peakSpeedKph {
    double maxSpeed = 0.0;
    for (final s in _sessions) {
      for (final d in s.deliveries) {
        if (d.releaseSpeedKph > maxSpeed) maxSpeed = d.releaseSpeedKph;
      }
    }
    return maxSpeed > 0 ? maxSpeed : 133.5;
  }
  double get averageSpeedKph {
    final active = _sessions.where((s) => s.avgSpeedKph > 0).toList();
    if (active.isEmpty) return 128.5;
    return active.fold(0.0, (sum, s) => sum + s.avgSpeedKph) / active.length;
  }

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sessions = await _apiService.getSessions();
      if (_sessions.isNotEmpty) {
        _currentSession = _sessions.first;
      }
    } catch (e) {
      _errorMessage = 'Failed to load sessions: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectSession(int sessionId) async {
    try {
      _currentSession = await _apiService.getSession(sessionId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Could not load session $sessionId';
      notifyListeners();
    }
  }

  Future<BowlingSession> createNewSession({
    required String title,
    String pitchType = 'turf',
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final session = await _apiService.createSession(
        title: title,
        pitchType: pitchType,
      );
      _sessions.insert(0, session);
      _currentSession = session;
      return session;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Delivery?> uploadDelivery({
    required String filePath,
    int? targetSessionId,
  }) async {
    final sessionId = targetSessionId ?? _currentSession?.id ?? 1;
    _isUploading = true;
    _uploadProgress = 0.0;
    _uploadStatusMessage = 'Initiating video analysis...';
    notifyListeners();

    try {
      final delivery = await _apiService.uploadDeliveryVideo(
        sessionId: sessionId,
        filePath: filePath,
        onProgress: (progress, status) {
          _uploadProgress = progress;
          _uploadStatusMessage = status;
          notifyListeners();
        },
      );

      // Refresh current session
      await selectSession(sessionId);
      _sessions = await _apiService.getSessions();
      return delivery;
    } catch (e) {
      _errorMessage = 'Video analysis failed: $e';
      return null;
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }
}
