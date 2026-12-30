import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/video_info.dart';
import '../services/video_service.dart';
import '../theme/app_colors.dart';
import 'common.dart';

/// Uploads a video while showing a progress dialog. Returns null on failure.
Future<VideoInfo?> uploadVideoWithProgress(BuildContext context, {required int sessionId, required String path, String? fileName, int? deliveryId}) async {
  final service = context.read<VideoService>();
  final progress = ValueNotifier<double>(0);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Uploading video'),
        content: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (_, value, __) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: value == 0 ? null : value, minHeight: 6, color: AppColors.green, backgroundColor: AppColors.border),
              const SizedBox(height: 12),
              Text(value == 0 ? 'Starting…' : '${(value * 100).toStringAsFixed(0)}%'),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    final video = await service.upload(sessionId, path, fileName: fileName, deliveryId: deliveryId, onProgress: (p) => progress.value = p);
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      showMessage(context, 'Video uploaded (${video.displayName}).');
    }
    return video;
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      showMessage(context, e.toString(), error: true);
    }
    return null;
  } finally {
    progress.dispose();
  }
}

/// Runs automated AI ball-tracking & pitch analysis on an uploaded video.
Future<VideoAnalysisResult?> analyzeVideoWithProgress(BuildContext context, {required int videoId}) async {
  final service = context.read<VideoService>();
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Analyzing delivery video'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(minHeight: 6, color: AppColors.green, backgroundColor: AppColors.border),
            SizedBox(height: 14),
            Text('Detecting ball, tracking trajectory, and calculating pitch speed…'),
          ],
        ),
      ),
    ),
  );
  try {
    final result = await service.analyze(videoId);
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    return result;
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      showMessage(context, e.toString(), error: true);
    }
    return null;
  }
}
