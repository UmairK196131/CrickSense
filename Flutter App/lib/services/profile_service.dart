import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../core/api_client.dart';
import '../models/profile.dart';

class ProfileService {
  ProfileService(this._api);

  final ApiClient _api;

  /// Increases after every photo upload so avatars reload the new picture.
  static final photoVersion = ValueNotifier<int>(0);

  Future<BowlerProfile> getProfile() async => BowlerProfile.fromJson(await _api.get('/profile') as Map<String, dynamic>);

  Future<BowlerProfile> updateProfile({
    required String fullName,
    int? age,
    String? bowlingStyle,
    String? bowlingArm,
    double? height,
  }) async {
    final data = await _api.put('/profile', body: {
      'full_name': fullName.trim(),
      'age': age,
      'bowling_style': bowlingStyle,
      'bowling_arm': bowlingArm,
      'height': height,
    });
    return BowlerProfile.fromJson(data as Map<String, dynamic>);
  }

  Future<BowlerProfile> uploadPhoto(String filePath, String fileName) async {
    final ext = fileName.split('.').last.toLowerCase();
    final form = FormData.fromMap({
      'photo': await MultipartFile.fromFile(
        filePath,
        filename: fileName,
        contentType: DioMediaType('image', ext == 'jpg' ? 'jpeg' : ext),
      ),
    });
    final profile = BowlerProfile.fromJson(await _api.upload('/profile/photo', form) as Map<String, dynamic>);
    photoVersion.value++;
    return profile;
  }

  /// URL of the photo. [version] changes after an upload so the image is reloaded.
  String photoUrl(int version) => ApiConfig.url('/profile/photo?v=$version');
  Map<String, String> get authHeaders => _api.authHeaders;
}
