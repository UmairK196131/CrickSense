import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../core/api_client.dart';
import '../models/video_info.dart';

class VideoService {
  VideoService(this._api);

  final ApiClient _api;

  static const _types = {
    'mp4': 'mp4',
    'mov': 'quicktime',
    '3gp': '3gpp',
    'mkv': 'x-matroska',
    'webm': 'webm',
    'avi': 'x-msvideo',
  };

  Future<VideoInfo> upload(int sessionId, String filePath, {String? fileName, int? deliveryId, void Function(double)? onProgress}) async {
    final name = fileName ?? filePath.split('/').last;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'mp4';
    final form = FormData.fromMap({
      'video': await MultipartFile.fromFile(filePath, filename: name, contentType: DioMediaType('video', _types[ext] ?? 'mp4')),
      if (deliveryId != null) 'delivery_id': deliveryId.toString(),
    });
    return VideoInfo.fromJson(await _api.upload('/sessions/$sessionId/videos', form, onProgress: onProgress) as Map<String, dynamic>);
  }

  Future<List<VideoInfo>> list(int sessionId) async =>
      (await _api.get('/sessions/$sessionId/videos') as List).map((e) => VideoInfo.fromJson(e as Map<String, dynamic>)).toList();

  Future<VideoInfo> get(int id) async => VideoInfo.fromJson(await _api.get('/videos/$id') as Map<String, dynamic>);

  Future<VideoAnalysisResult> analyze(int id) async =>
      VideoAnalysisResult.fromJson(await _api.post('/videos/$id/analyze') as Map<String, dynamic>);

  Future<void> delete(int id) => _api.delete('/videos/$id');

  String streamUrl(VideoInfo video) => ApiConfig.url(video.downloadUrl);
  String annotatedStreamUrl(VideoInfo video) => ApiConfig.url(video.annotatedUrl ?? '/videos/${video.id}/annotated');
  Map<String, String> get authHeaders => _api.authHeaders;
}
