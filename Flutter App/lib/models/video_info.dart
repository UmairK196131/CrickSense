import 'json_utils.dart';

class VideoAnalysisResult {
  VideoAnalysisResult({
    required this.videoId,
    required this.ballDetected,
    this.speed,
    this.distance,
    this.deliveryTime,
    this.swingAngle,
    this.line,
    this.length,
    this.pitchLocation,
    this.pitchX,
    this.pitchY,
    this.bounceFrame,
    this.ballDetectedFrames = 0,
    this.framesProcessed = 0,
    this.detectionMethod = 'none',
    this.impactVerdict = 'no_impact',
    this.annotatedAvailable = false,
    this.annotatedUrl,
    this.message = '',
  });

  final int videoId;
  final bool ballDetected;
  final double? speed;
  final double? distance;
  final double? deliveryTime;
  final double? swingAngle;
  final String? line;
  final String? length;
  final String? pitchLocation;
  final double? pitchX;
  final double? pitchY;
  final int? bounceFrame;
  final int ballDetectedFrames;
  final int framesProcessed;
  final String detectionMethod;
  final String impactVerdict;
  final bool annotatedAvailable;
  final String? annotatedUrl;
  final String message;

  factory VideoAnalysisResult.fromJson(Map<String, dynamic> json) => VideoAnalysisResult(
        videoId: asInt(json['video_id']),
        ballDetected: json['ball_detected'] == true,
        speed: asDouble(json['speed']),
        distance: asDouble(json['distance']),
        deliveryTime: asDouble(json['delivery_time']),
        swingAngle: asDouble(json['swing_angle']),
        line: json['line'] as String?,
        length: json['length'] as String?,
        pitchLocation: json['pitch_location'] as String?,
        pitchX: asDouble(json['pitch_x']),
        pitchY: asDouble(json['pitch_y']),
        bounceFrame: json['bounce_frame'] == null ? null : asInt(json['bounce_frame']),
        ballDetectedFrames: asInt(json['ball_detected_frames']),
        framesProcessed: asInt(json['frames_processed']),
        detectionMethod: (json['detection_method'] as String?) ?? 'none',
        impactVerdict: (json['impact_verdict'] as String?) ?? 'no_impact',
        annotatedAvailable: json['annotated_available'] == true,
        annotatedUrl: json['annotated_url'] as String?,
        message: (json['message'] as String?) ?? '',
      );
}

class VideoInfo {
  VideoInfo({
    required this.id,
    required this.sessionId,
    required this.fileName,
    this.originalName,
    required this.fileSize,
    this.contentType,
    required this.createdAt,
    required this.downloadUrl,
    this.hasAnnotated = false,
    this.annotatedUrl,
  });

  final int id;
  final int sessionId;
  final String fileName;
  final String? originalName;
  final int fileSize;
  final String? contentType;
  final DateTime createdAt;
  final String downloadUrl; // relative path, e.g. /videos/3/file
  final bool hasAnnotated;
  final String? annotatedUrl;

  String get displayName => (originalName == null || originalName!.isEmpty) ? fileName : originalName!.split('/').last;

  factory VideoInfo.fromJson(Map<String, dynamic> json) => VideoInfo(
        id: asInt(json['id']),
        sessionId: asInt(json['session_id']),
        fileName: json['file_name'] as String,
        originalName: json['original_name'] as String?,
        fileSize: asInt(json['file_size']),
        contentType: json['content_type'] as String?,
        createdAt: asDate(json['created_at']),
        downloadUrl: json['download_url'] as String,
        hasAnnotated: json['has_annotated'] == true,
        annotatedUrl: json['annotated_url'] as String?,
      );
}
