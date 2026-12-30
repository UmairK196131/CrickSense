import 'json_utils.dart';

/// One delivery as stored by the backend.
class Delivery {
  Delivery({
    required this.id,
    required this.sessionId,
    required this.deliveryNumber,
    this.speed,
    this.speedSource,
    this.distance,
    this.deliveryTime,
    this.swingAngle,
    required this.line,
    required this.length,
    this.pitchLocation,
    this.pitchX,
    this.pitchY,
    required this.isAccurate,
    required this.hitTarget,
    required this.batsmanBeaten,
    this.outcome,
    required this.qualityScore,
    required this.threatScore,
    this.notes,
    this.videoId,
    required this.createdAt,
  });

  final int id;
  final int sessionId;
  final int deliveryNumber;
  final double? speed;
  final String? speedSource; // "manual" or "calculated"
  final double? distance;
  final double? deliveryTime;
  final double? swingAngle;
  final String line;
  final String length;
  final String? pitchLocation;
  final double? pitchX;
  final double? pitchY;
  final bool isAccurate;
  final bool hitTarget;
  final bool batsmanBeaten;
  final String? outcome;
  final double qualityScore;
  final double threatScore;
  final String? notes;
  final int? videoId;
  final DateTime createdAt;

  bool get isSpeedCalculated => speedSource == 'calculated';
  bool get isSpeedAiTracked => speedSource == 'ai_tracked';

  factory Delivery.fromJson(Map<String, dynamic> json) => Delivery(
        id: asInt(json['id']),
        sessionId: asInt(json['session_id']),
        deliveryNumber: asInt(json['delivery_number']),
        speed: asDouble(json['speed']),
        speedSource: json['speed_source'] as String?,
        distance: asDouble(json['distance']),
        deliveryTime: asDouble(json['delivery_time']),
        swingAngle: asDouble(json['swing_angle']),
        line: json['line'] as String,
        length: json['length'] as String,
        pitchLocation: json['pitch_location'] as String?,
        pitchX: asDouble(json['pitch_x']),
        pitchY: asDouble(json['pitch_y']),
        isAccurate: json['is_accurate'] == true,
        hitTarget: json['hit_target'] == true,
        batsmanBeaten: json['batsman_beaten'] == true,
        outcome: json['outcome'] as String?,
        qualityScore: asDouble(json['delivery_quality_score']) ?? 0,
        threatScore: asDouble(json['wicket_threat_score']) ?? 0,
        notes: json['notes'] as String?,
        videoId: json['video_id'] == null ? null : asInt(json['video_id']),
        createdAt: asDate(json['created_at']),
      );
}

/// Values from the delivery form, sent to POST/PUT.
class DeliveryInput {
  DeliveryInput({
    this.deliveryNumber,
    this.speed,
    this.speedSource,
    this.distance,
    this.deliveryTime,
    this.swingAngle,
    required this.line,
    required this.length,
    this.pitchLocation,
    this.pitchX,
    this.pitchY,
    this.isAccurate = false,
    this.hitTarget = false,
    this.batsmanBeaten = false,
    this.outcome,
    this.notes,
    this.videoId,
  });

  final int? deliveryNumber;
  final double? speed;
  final String? speedSource;
  final double? distance;
  final double? deliveryTime;
  final double? swingAngle;
  final String line;
  final String length;
  final String? pitchLocation;
  final double? pitchX;
  final double? pitchY;
  final bool isAccurate;
  final bool hitTarget;
  final bool batsmanBeaten;
  final String? outcome;
  final String? notes;
  final int? videoId;

  Map<String, dynamic> toJson() => {
        if (deliveryNumber != null) 'delivery_number': deliveryNumber,
        'speed': speed,
        if (speedSource != null) 'speed_source': speedSource,
        'distance': distance,
        'delivery_time': deliveryTime,
        'swing_angle': swingAngle,
        'line': line,
        'length': length,
        'pitch_location': pitchLocation,
        'pitch_x': pitchX,
        'pitch_y': pitchY,
        'is_accurate': isAccurate,
        'hit_target': hitTarget,
        'batsman_beaten': batsmanBeaten,
        'outcome': outcome,
        'notes': (notes == null || notes!.trim().isEmpty) ? null : notes!.trim(),
        'video_id': videoId,
      };
}
