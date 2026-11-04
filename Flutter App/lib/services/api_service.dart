import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import '../core/constants.dart';
import '../models/session.dart';
import '../models/delivery.dart';
import '../models/ai_feedback.dart';
import 'mock_data.dart';

class ApiService {
  final Dio _dio;
  final List<BowlingSession> _localSessions = List.from(MockData.initialSessions);

  ApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConstants.apiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
              ),
            );

  // Fetch all sessions
  Future<List<BowlingSession>> getSessions() async {
    if (AppConstants.useMockData) {
      await Future.delayed(const Duration(milliseconds: 300));
      return List.unmodifiable(_localSessions);
    }

    try {
      final response = await _dio.get('/sessions');
      final list = (response.data as List)
          .map((json) => BowlingSession.fromJson(json))
          .toList();
      return list;
    } catch (e) {
      // Graceful fallback to mock data if backend not reachable
      return List.unmodifiable(_localSessions);
    }
  }

  // Fetch single session with all deliveries
  Future<BowlingSession> getSession(int id) async {
    if (AppConstants.useMockData) {
      await Future.delayed(const Duration(milliseconds: 200));
      return _localSessions.firstWhere(
        (s) => s.id == id,
        orElse: () => _localSessions.first,
      );
    }

    try {
      final response = await _dio.get('/sessions/$id');
      return BowlingSession.fromJson(response.data);
    } catch (e) {
      return _localSessions.firstWhere((s) => s.id == id);
    }
  }

  // Create a new bowling session
  Future<BowlingSession> createSession({
    required String title,
    String pitchType = 'turf',
  }) async {
    if (AppConstants.useMockData) {
      await Future.delayed(const Duration(milliseconds: 400));
      final newSession = BowlingSession(
        id: DateTime.now().millisecondsSinceEpoch % 10000,
        userId: MockData.defaultUser.id,
        title: title.isEmpty ? 'Bowling Net Session' : title,
        date: DateTime.now(),
        pitchType: pitchType,
        totalDeliveries: 0,
        avgSpeedKph: 0.0,
        consistencyScore: 0.0,
        deliveries: [],
      );
      _localSessions.insert(0, newSession);
      return newSession;
    }

    try {
      final response = await _dio.post('/sessions', data: {
        'title': title,
        'pitch_type': pitchType,
        'user_id': MockData.defaultUser.id,
      });
      return BowlingSession.fromJson(response.data);
    } catch (e) {
      // Fallback
      final fallback = BowlingSession(
        id: DateTime.now().millisecondsSinceEpoch % 10000,
        userId: 1,
        title: title,
        date: DateTime.now(),
        totalDeliveries: 0,
        avgSpeedKph: 0.0,
        consistencyScore: 0.0,
      );
      _localSessions.insert(0, fallback);
      return fallback;
    }
  }

  // Upload delivery video and trigger AI processing
  Future<Delivery> uploadDeliveryVideo({
    required int sessionId,
    required String filePath,
    void Function(double progress, String statusMessage)? onProgress,
  }) async {
    if (AppConstants.useMockData) {
      // Realistic simulation of AI pipeline processing steps
      onProgress?.call(0.20, 'Uploading video to processing engine...');
      await Future.delayed(const Duration(milliseconds: 700));

      onProgress?.call(0.50, 'Extracting frames & detecting cricket ball (YOLOv8)...');
      await Future.delayed(const Duration(milliseconds: 900));

      onProgress?.call(0.80, 'Tracking trajectory & computing pitch homography...');
      await Future.delayed(const Duration(milliseconds: 800));

      onProgress?.call(0.95, 'Synthesizing AI coaching recommendations...');
      await Future.delayed(const Duration(milliseconds: 500));

      // Generate a realistic delivery result
      final random = Random();
      final speed = 124.0 + random.nextDouble() * 12.0; // 124 - 136 km/h
      final speedMph = speed * 0.621371;
      final pitchY = 3.5 + random.nextDouble() * 3.5;   // 3.5 - 7.0 m
      final pitchX = -0.25 + random.nextDouble() * 0.50;// -0.25 to +0.25 m

      String lengthClass = 'good_length';
      if (pitchY < 2.0) {
        lengthClass = 'yorker';
      } else if (pitchY < 4.0) {
        lengthClass = 'full';
      } else if (pitchY > 6.5) {
        lengthClass = 'short';
      }

      String lineClass = 'off_stump';
      if (pitchX > 0.15) {
        lineClass = 'outside_off';
      } else if (pitchX < -0.15) {
        lineClass = 'down_leg';
      }

      final delivery = Delivery(
        id: DateTime.now().millisecondsSinceEpoch % 10000,
        sessionId: sessionId,
        deliveryNumber: _getNextDeliveryNumber(sessionId),
        rawVideoPath: filePath,
        annotatedVideoPath: filePath,
        status: DeliveryStatus.completed,
        releaseSpeedKph: double.parse(speed.toStringAsFixed(1)),
        releaseSpeedMph: double.parse(speedMph.toStringAsFixed(1)),
        pitchX: double.parse(pitchX.toStringAsFixed(2)),
        pitchY: double.parse(pitchY.toStringAsFixed(2)),
        lineClassification: lineClass,
        lengthClassification: lengthClass,
        swingDeviationDeg: double.parse((0.5 + random.nextDouble() * 2.0).toStringAsFixed(1)),
        createdAt: DateTime.now(),
        feedback: AiFeedback(
          deliveryId: DateTime.now().millisecondsSinceEpoch % 10000,
          coachingTip: 'Delivery pitched on ${lengthClass.replaceAll('_', ' ')} ($pitchY m) targeting $lineClass. Seam angled nicely toward the slips.',
          drillRecommendation: 'Maintain this arm speed and repeat across consecutive balls in this spell.',
          ruleFindings: [lengthClass, lineClass],
        ),
      );

      _addDeliveryToSession(sessionId, delivery);
      onProgress?.call(1.0, 'Analysis Complete!');
      return delivery;
    }

    // Real API call when useMockData is false
    final formData = FormData.fromMap({
      'video': await MultipartFile.fromFile(filePath, filename: 'delivery.mp4'),
    });

    final response = await _dio.post(
      '/sessions/$sessionId/deliveries/upload',
      data: formData,
      onSendProgress: (sent, total) {
        if (total > 0) {
          final progress = sent / total;
          onProgress?.call(progress * 0.5, 'Uploading video (${(progress * 100).toInt()}%)...');
        }
      },
    );

    return Delivery.fromJson(response.data);
  }

  int _getNextDeliveryNumber(int sessionId) {
    final idx = _localSessions.indexWhere((s) => s.id == sessionId);
    if (idx != -1) {
      return _localSessions[idx].deliveries.length + 1;
    }
    return 1;
  }

  void _addDeliveryToSession(int sessionId, Delivery delivery) {
    final idx = _localSessions.indexWhere((s) => s.id == sessionId);
    if (idx != -1) {
      final session = _localSessions[idx];
      final updatedDeliveries = List<Delivery>.from(session.deliveries)..add(delivery);
      final avgSpeed = updatedDeliveries
              .map((d) => d.releaseSpeedKph)
              .reduce((a, b) => a + b) /
          updatedDeliveries.length;

      _localSessions[idx] = session.copyWith(
        totalDeliveries: updatedDeliveries.length,
        avgSpeedKph: double.parse(avgSpeed.toStringAsFixed(1)),
        consistencyScore: min(95.0, 70.0 + updatedDeliveries.length * 3.0),
        deliveries: updatedDeliveries,
      );
    }
  }
}
