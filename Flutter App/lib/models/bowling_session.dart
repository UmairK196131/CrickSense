import 'delivery.dart';
import 'json_utils.dart';
import 'video_info.dart';

class BowlingSession {
  BowlingSession({
    required this.id,
    required this.sessionName,
    this.bowlingStyle,
    this.bowlingArm,
    this.location,
    this.notes,
    required this.startTime,
    this.endTime,
    required this.status,
    required this.durationSeconds,
    required this.totalDeliveries,
    this.averageSpeed,
    this.bestSpeed,
    this.accuracy,
    this.consistencyScore,
    this.averageQualityScore,
    this.averageThreatScore,
    required this.videoCount,
  });

  final int id;
  final String sessionName;
  final String? bowlingStyle;
  final String? bowlingArm;
  final String? location;
  final String? notes;
  final DateTime startTime;
  final DateTime? endTime;
  final String status; // "active" or "completed"
  final int durationSeconds;
  final int totalDeliveries;
  final double? averageSpeed;
  final double? bestSpeed;
  final double? accuracy;
  final double? consistencyScore;
  final double? averageQualityScore;
  final double? averageThreatScore;
  final int videoCount;

  bool get isActive => status == 'active';

  factory BowlingSession.fromJson(Map<String, dynamic> json) => BowlingSession(
        id: asInt(json['id']),
        sessionName: json['session_name'] as String,
        bowlingStyle: json['bowling_style'] as String?,
        bowlingArm: json['bowling_arm'] as String?,
        location: json['location'] as String?,
        notes: json['notes'] as String?,
        startTime: asDate(json['start_time']),
        endTime: asDateOrNull(json['end_time']),
        status: json['status'] as String,
        durationSeconds: asInt(json['duration_seconds']),
        totalDeliveries: asInt(json['total_deliveries']),
        averageSpeed: asDouble(json['average_speed']),
        bestSpeed: asDouble(json['best_speed']),
        accuracy: asDouble(json['accuracy']),
        consistencyScore: asDouble(json['consistency_score']),
        averageQualityScore: asDouble(json['average_quality_score']),
        averageThreatScore: asDouble(json['average_threat_score']),
        videoCount: asInt(json['video_count']),
      );
}

/// A session together with its deliveries and videos (GET /sessions/{id}).
class SessionDetail {
  SessionDetail({required this.session, required this.deliveries, required this.videos});

  final BowlingSession session;
  final List<Delivery> deliveries;
  final List<VideoInfo> videos;

  factory SessionDetail.fromJson(Map<String, dynamic> json) => SessionDetail(
        session: BowlingSession.fromJson(json),
        deliveries: (json['deliveries'] as List).map((e) => Delivery.fromJson(e as Map<String, dynamic>)).toList(),
        videos: (json['videos'] as List).map((e) => VideoInfo.fromJson(e as Map<String, dynamic>)).toList(),
      );
}
