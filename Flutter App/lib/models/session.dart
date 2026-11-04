import 'delivery.dart';

class BowlingSession {
  final int id;
  final int userId;
  final String title;
  final DateTime date;
  final String pitchType; // 'turf', 'synthetic', 'cement'
  final int totalDeliveries;
  final double avgSpeedKph;
  final double consistencyScore; // 0.0 - 100.0 %
  final List<Delivery> deliveries;

  const BowlingSession({
    required this.id,
    required this.userId,
    required this.title,
    required this.date,
    this.pitchType = 'turf',
    required this.totalDeliveries,
    required this.avgSpeedKph,
    required this.consistencyScore,
    this.deliveries = const [],
  });

  factory BowlingSession.fromJson(Map<String, dynamic> json) {
    return BowlingSession(
      id: json['id'] ?? 0,
      userId: json['user_id'] ?? 1,
      title: json['title'] ?? 'Net Practice',
      date: json['date'] != null
          ? DateTime.tryParse(json['date']) ?? DateTime.now()
          : DateTime.now(),
      pitchType: json['pitch_type'] ?? 'turf',
      totalDeliveries: json['total_deliveries'] ?? 0,
      avgSpeedKph: (json['avg_speed_kph'] as num?)?.toDouble() ?? 0.0,
      consistencyScore: (json['consistency_score'] as num?)?.toDouble() ?? 0.0,
      deliveries: (json['deliveries'] as List<dynamic>?)
              ?.map((e) => Delivery.fromJson(e))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'date': date.toIso8601String(),
    'pitch_type': pitchType,
    'total_deliveries': totalDeliveries,
    'avg_speed_kph': avgSpeedKph,
    'consistency_score': consistencyScore,
    'deliveries': deliveries.map((d) => d.toJson()).toList(),
  };

  BowlingSession copyWith({
    int? id,
    int? userId,
    String? title,
    DateTime? date,
    String? pitchType,
    int? totalDeliveries,
    double? avgSpeedKph,
    double? consistencyScore,
    List<Delivery>? deliveries,
  }) {
    return BowlingSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      date: date ?? this.date,
      pitchType: pitchType ?? this.pitchType,
      totalDeliveries: totalDeliveries ?? this.totalDeliveries,
      avgSpeedKph: avgSpeedKph ?? this.avgSpeedKph,
      consistencyScore: consistencyScore ?? this.consistencyScore,
      deliveries: deliveries ?? this.deliveries,
    );
  }
}
