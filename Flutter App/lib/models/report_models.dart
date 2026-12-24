import 'bowling_session.dart';
import 'json_utils.dart';
import 'profile.dart';

/// One point on a per-session chart.
class SessionPoint {
  SessionPoint({
    required this.id,
    required this.sessionName,
    required this.startTime,
    required this.status,
    required this.totalDeliveries,
    this.averageSpeed,
    this.bestSpeed,
    this.accuracy,
    this.consistencyScore,
    this.averageQualityScore,
    this.averageThreatScore,
  });

  final int id;
  final String sessionName;
  final DateTime startTime;
  final String status;
  final int totalDeliveries;
  final double? averageSpeed;
  final double? bestSpeed;
  final double? accuracy;
  final double? consistencyScore;
  final double? averageQualityScore;
  final double? averageThreatScore;

  factory SessionPoint.fromJson(Map<String, dynamic> json) => SessionPoint(
        id: asInt(json['id']),
        sessionName: json['session_name'] as String,
        startTime: asDate(json['start_time']),
        status: json['status'] as String,
        totalDeliveries: asInt(json['total_deliveries']),
        averageSpeed: asDouble(json['average_speed']),
        bestSpeed: asDouble(json['best_speed']),
        accuracy: asDouble(json['accuracy']),
        consistencyScore: asDouble(json['consistency_score']),
        averageQualityScore: asDouble(json['average_quality_score']),
        averageThreatScore: asDouble(json['average_threat_score']),
      );
}

class DeliverySummary {
  DeliverySummary({
    required this.id,
    required this.sessionId,
    required this.sessionName,
    required this.sessionDate,
    required this.deliveryNumber,
    this.speed,
    this.speedSource,
    required this.line,
    required this.length,
    this.outcome,
    required this.qualityScore,
    required this.threatScore,
  });

  final int id;
  final int sessionId;
  final String sessionName;
  final DateTime sessionDate;
  final int deliveryNumber;
  final double? speed;
  final String? speedSource;
  final String line;
  final String length;
  final String? outcome;
  final double qualityScore;
  final double threatScore;

  static DeliverySummary? fromJsonOrNull(dynamic json) {
    if (json == null) return null;
    final m = json as Map<String, dynamic>;
    return DeliverySummary(
      id: asInt(m['id']),
      sessionId: asInt(m['session_id']),
      sessionName: m['session_name'] as String,
      sessionDate: asDate(m['session_date']),
      deliveryNumber: asInt(m['delivery_number']),
      speed: asDouble(m['speed']),
      speedSource: m['speed_source'] as String?,
      line: m['line'] as String,
      length: m['length'] as String,
      outcome: m['outcome'] as String?,
      qualityScore: asDouble(m['delivery_quality_score']) ?? 0,
      threatScore: asDouble(m['wicket_threat_score']) ?? 0,
    );
  }
}

class BestDeliveries {
  BestDeliveries({this.bestQuality, this.fastest, this.highestThreat});

  final DeliverySummary? bestQuality;
  final DeliverySummary? fastest;
  final DeliverySummary? highestThreat;

  factory BestDeliveries.fromJson(Map<String, dynamic> json) => BestDeliveries(
        bestQuality: DeliverySummary.fromJsonOrNull(json['best_quality']),
        fastest: DeliverySummary.fromJsonOrNull(json['fastest']),
        highestThreat: DeliverySummary.fromJsonOrNull(json['highest_threat']),
      );
}

class DashboardSummary {
  DashboardSummary({
    required this.fullName,
    this.bowlingStyle,
    this.bowlingArm,
    this.age,
    required this.hasProfilePicture,
    required this.stats,
    required this.recentSessions,
    this.activeSession,
    required this.chart,
  });

  final String fullName;
  final String? bowlingStyle;
  final String? bowlingArm;
  final int? age;
  final bool hasProfilePicture;
  final CareerStats stats;
  final List<BowlingSession> recentSessions;
  final BowlingSession? activeSession;
  final List<SessionPoint> chart;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>;
    return DashboardSummary(
      fullName: (json['user'] as Map<String, dynamic>)['full_name'] as String,
      bowlingStyle: profile['bowling_style'] as String?,
      bowlingArm: profile['bowling_arm'] as String?,
      age: profile['age'] == null ? null : asInt(profile['age']),
      hasProfilePicture: profile['has_profile_picture'] == true,
      stats: CareerStats.fromJson(json['stats'] as Map<String, dynamic>),
      recentSessions: (json['recent_sessions'] as List).map((e) => BowlingSession.fromJson(e as Map<String, dynamic>)).toList(),
      activeSession: json['active_session'] == null ? null : BowlingSession.fromJson(json['active_session'] as Map<String, dynamic>),
      chart: (json['performance_chart'] as List).map((e) => SessionPoint.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class OverallStats {
  OverallStats({
    required this.totalSessions,
    required this.totalDeliveries,
    required this.speedRecords,
    this.averageSpeed,
    this.bestSpeed,
    this.accuracy,
    this.consistencyScore,
    this.averageQualityScore,
    this.averageThreatScore,
    required this.batsmanBeatenCount,
    required this.targetHitCount,
  });

  final int totalSessions;
  final int totalDeliveries;
  final int speedRecords;
  final double? averageSpeed;
  final double? bestSpeed;
  final double? accuracy;
  final double? consistencyScore;
  final double? averageQualityScore;
  final double? averageThreatScore;
  final int batsmanBeatenCount;
  final int targetHitCount;

  factory OverallStats.fromJson(Map<String, dynamic> json) => OverallStats(
        totalSessions: asInt(json['total_sessions']),
        totalDeliveries: asInt(json['total_deliveries']),
        speedRecords: asInt(json['speed_records']),
        averageSpeed: asDouble(json['average_speed']),
        bestSpeed: asDouble(json['best_speed']),
        accuracy: asDouble(json['accuracy']),
        consistencyScore: asDouble(json['consistency_score']),
        averageQualityScore: asDouble(json['average_quality_score']),
        averageThreatScore: asDouble(json['average_threat_score']),
        batsmanBeatenCount: asInt(json['batsman_beaten_count']),
        targetHitCount: asInt(json['target_hit_count']),
      );
}

class ReportOverview {
  ReportOverview({
    required this.hasData,
    required this.overall,
    required this.sessions,
    required this.lineDistribution,
    required this.lengthDistribution,
    required this.outcomeDistribution,
    required this.best,
  });

  final bool hasData;
  final OverallStats overall;
  final List<SessionPoint> sessions;
  final Map<String, int> lineDistribution;
  final Map<String, int> lengthDistribution;
  final Map<String, int> outcomeDistribution;
  final BestDeliveries best;

  static Map<String, int> _counts(dynamic json) =>
      (json as Map<String, dynamic>).map((key, value) => MapEntry(key, asInt(value)));

  factory ReportOverview.fromJson(Map<String, dynamic> json) => ReportOverview(
        hasData: json['has_data'] == true,
        overall: OverallStats.fromJson(json['overall'] as Map<String, dynamic>),
        sessions: (json['sessions'] as List).map((e) => SessionPoint.fromJson(e as Map<String, dynamic>)).toList(),
        lineDistribution: _counts(json['line_distribution']),
        lengthDistribution: _counts(json['length_distribution']),
        outcomeDistribution: _counts(json['outcome_distribution']),
        best: BestDeliveries.fromJson(json['best'] as Map<String, dynamic>),
      );
}

class SessionComparison {
  SessionComparison({required this.a, required this.b, required this.differences});

  final SessionPoint a;
  final SessionPoint b;
  final Map<String, double?> differences;

  factory SessionComparison.fromJson(Map<String, dynamic> json) => SessionComparison(
        a: SessionPoint.fromJson(json['session_a'] as Map<String, dynamic>),
        b: SessionPoint.fromJson(json['session_b'] as Map<String, dynamic>),
        differences: (json['differences'] as Map<String, dynamic>).map((k, v) => MapEntry(k, asDouble(v))),
      );
}
