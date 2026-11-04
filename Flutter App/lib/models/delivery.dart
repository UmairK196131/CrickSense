import 'ai_feedback.dart';

enum DeliveryStatus { queued, processing, completed, failed }

class Delivery {
  final int id;
  final int sessionId;
  final int deliveryNumber;
  final String? rawVideoPath;
  final String? annotatedVideoPath;
  final DeliveryStatus status;
  final double releaseSpeedKph;
  final double releaseSpeedMph;
  final double pitchX; // Lateral distance from middle stump in meters (-0.5 to +0.5)
  final double pitchY; // Longitudinal distance from batting stumps in meters (0 to 20.12)
  final String lineClassification; // 'outside_off', 'off_stump', 'middle_stump', 'leg_stump', 'down_leg'
  final String lengthClassification; // 'yorker', 'full', 'good_length', 'short', 'bouncer'
  final double swingDeviationDeg;
  final DateTime createdAt;
  final AiFeedback? feedback;

  const Delivery({
    required this.id,
    required this.sessionId,
    required this.deliveryNumber,
    this.rawVideoPath,
    this.annotatedVideoPath,
    this.status = DeliveryStatus.completed,
    required this.releaseSpeedKph,
    required this.releaseSpeedMph,
    required this.pitchX,
    required this.pitchY,
    required this.lineClassification,
    required this.lengthClassification,
    required this.swingDeviationDeg,
    required this.createdAt,
    this.feedback,
  });

  String get formattedSpeed => '${releaseSpeedKph.toStringAsFixed(1)} km/h';
  String get formattedSpeedMph => '${releaseSpeedMph.toStringAsFixed(1)} mph';
  String get formattedLength => lengthClassification.replaceAll('_', ' ').toUpperCase();
  String get formattedLine => lineClassification.replaceAll('_', ' ').toUpperCase();

  factory Delivery.fromJson(Map<String, dynamic> json) {
    return Delivery(
      id: json['id'] ?? 0,
      sessionId: json['session_id'] ?? 0,
      deliveryNumber: json['delivery_number'] ?? 1,
      rawVideoPath: json['raw_video_path'],
      annotatedVideoPath: json['annotated_video_path'],
      status: _parseStatus(json['status']),
      releaseSpeedKph: (json['release_speed_kph'] as num?)?.toDouble() ?? 0.0,
      releaseSpeedMph: (json['release_speed_mph'] as num?)?.toDouble() ?? 0.0,
      pitchX: (json['pitch_x'] as num?)?.toDouble() ?? 0.0,
      pitchY: (json['pitch_y'] as num?)?.toDouble() ?? 0.0,
      lineClassification: json['line_classification'] ?? 'good_length',
      lengthClassification: json['length_classification'] ?? 'off_stump',
      swingDeviationDeg: (json['swing_deviation_deg'] as num?)?.toDouble() ?? 0.0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at']) ?? DateTime.now()
          : DateTime.now(),
      feedback: json['ai_feedback'] != null
          ? AiFeedback.fromJson(json['ai_feedback'])
          : null,
    );
  }

  static DeliveryStatus _parseStatus(dynamic value) {
    switch (value?.toString().toLowerCase()) {
      case 'queued':
        return DeliveryStatus.queued;
      case 'processing':
        return DeliveryStatus.processing;
      case 'completed':
        return DeliveryStatus.completed;
      case 'failed':
      default:
        return DeliveryStatus.completed;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'session_id': sessionId,
    'delivery_number': deliveryNumber,
    'raw_video_path': rawVideoPath,
    'annotated_video_path': annotatedVideoPath,
    'status': status.name,
    'release_speed_kph': releaseSpeedKph,
    'release_speed_mph': releaseSpeedMph,
    'pitch_x': pitchX,
    'pitch_y': pitchY,
    'line_classification': lineClassification,
    'length_classification': lengthClassification,
    'swing_deviation_deg': swingDeviationDeg,
    'created_at': createdAt.toIso8601String(),
    'ai_feedback': feedback?.toJson(),
  };
}
