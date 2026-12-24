import 'json_utils.dart';

/// Career statistics calculated by the backend from all saved deliveries.
class CareerStats {
  CareerStats({
    required this.totalSessions,
    required this.totalDeliveries,
    this.averageSpeed,
    this.bestSpeed,
    this.accuracy,
    this.consistencyScore,
    this.averageQualityScore,
    this.averageThreatScore,
  });

  final int totalSessions;
  final int totalDeliveries;
  final double? averageSpeed;
  final double? bestSpeed;
  final double? accuracy;
  final double? consistencyScore;
  final double? averageQualityScore;
  final double? averageThreatScore;

  factory CareerStats.fromJson(Map<String, dynamic> json) => CareerStats(
        totalSessions: asInt(json['total_sessions']),
        totalDeliveries: asInt(json['total_deliveries']),
        averageSpeed: asDouble(json['average_speed']),
        bestSpeed: asDouble(json['best_speed']),
        accuracy: asDouble(json['accuracy']),
        consistencyScore: asDouble(json['consistency_score']),
        averageQualityScore: asDouble(json['average_quality_score']),
        averageThreatScore: asDouble(json['average_threat_score']),
      );
}

class BowlerProfile {
  BowlerProfile({
    required this.userId,
    required this.fullName,
    required this.email,
    this.age,
    this.bowlingStyle,
    this.bowlingArm,
    this.height,
    required this.hasProfilePicture,
    required this.stats,
  });

  final int userId;
  final String fullName;
  final String email;
  final int? age;
  final String? bowlingStyle;
  final String? bowlingArm;
  final double? height;
  final bool hasProfilePicture;
  final CareerStats stats;

  bool get isComplete => age != null && bowlingStyle != null && bowlingArm != null;

  factory BowlerProfile.fromJson(Map<String, dynamic> json) => BowlerProfile(
        userId: asInt(json['user_id']),
        fullName: json['full_name'] as String,
        email: json['email'] as String,
        age: json['age'] == null ? null : asInt(json['age']),
        bowlingStyle: json['bowling_style'] as String?,
        bowlingArm: json['bowling_arm'] as String?,
        height: asDouble(json['height']),
        hasProfilePicture: json['has_profile_picture'] == true,
        stats: CareerStats.fromJson(json['stats'] as Map<String, dynamic>),
      );
}
