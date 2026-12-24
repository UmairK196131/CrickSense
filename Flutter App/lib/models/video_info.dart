import 'json_utils.dart';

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
  });

  final int id;
  final int sessionId;
  final String fileName;
  final String? originalName;
  final int fileSize;
  final String? contentType;
  final DateTime createdAt;
  final String downloadUrl; // relative path, e.g. /videos/3/file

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
      );
}
