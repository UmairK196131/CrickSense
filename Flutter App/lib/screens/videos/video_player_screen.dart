import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/formatters.dart';
import '../../models/video_info.dart';
import '../../services/video_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';

/// Plays an uploaded video (streamed from the backend) or a local recording.
/// When AI ball tracking has been run on a remote video, lets the bowler toggle
/// between the original clip and the trajectory-annotated overlay.
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen.remote({super.key, required VideoInfo this.video}) : path = null;
  const VideoPlayerScreen.local({super.key, required String this.path}) : video = null;

  final VideoInfo? video;
  final String? path;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  String? _error;
  double _speed = 1.0;
  bool _showAnnotated = false;

  @override
  void initState() {
    super.initState();
    _showAnnotated = widget.video?.hasAnnotated ?? false;
    _init();
  }

  Future<void> _init() async {
    final old = _controller;
    _controller = null;
    await old?.dispose();
    if (!mounted) return;
    setState(() => _error = null);

    final VideoPlayerController controller;
    if (widget.video != null) {
      final service = context.read<VideoService>();
      final url = (_showAnnotated && widget.video!.hasAnnotated)
          ? service.annotatedStreamUrl(widget.video!)
          : service.streamUrl(widget.video!);
      controller = VideoPlayerController.networkUrl(Uri.parse(url), httpHeaders: service.authHeaders);
    } else {
      controller = VideoPlayerController.file(File(widget.path!));
    }
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setPlaybackSpeed(_speed);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() => _controller = controller);
      await controller.play();
    } catch (e) {
      await controller.dispose();
      if (mounted) setState(() => _error = 'This video could not be played. ($e)');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _setSpeed(double speed) async {
    await _controller?.setPlaybackSpeed(speed);
    setState(() => _speed = speed);
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final video = widget.video;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: Text(video?.displayName ?? 'Recording preview', overflow: TextOverflow.ellipsis)),
      body: _error != null
          ? EmptyState(icon: Icons.error_outline, title: 'Playback failed', message: _error)
          : c == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  children: [
                    AspectRatio(
                      aspectRatio: c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
                      child: GestureDetector(
                        onTap: () => c.value.isPlaying ? c.pause() : c.play(),
                        child: Stack(alignment: Alignment.center, children: [
                          VideoPlayer(c),
                          if (!c.value.isPlaying) const Icon(Icons.play_circle_fill, size: 72, color: Colors.white70),
                        ]),
                      ),
                    ),
                    VideoProgressIndicator(c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: AppColors.green, bufferedColor: Colors.white24)),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          IconButton.filled(
                            onPressed: () => c.value.isPlaying ? c.pause() : c.play(),
                            icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow),
                          ),
                          const SizedBox(width: 12),
                          Text('${Fmt.duration(c.value.position.inSeconds)} / ${Fmt.duration(c.value.duration.inSeconds)}', style: const TextStyle(color: Colors.white)),
                        ]),
                        if (video != null && video.hasAnnotated) ...[
                          const SizedBox(height: 16),
                          const Text('Video overlay', style: TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, label: Text('Original')),
                              ButtonSegment(value: true, icon: Icon(Icons.auto_awesome, size: 16), label: Text('AI Tracked')),
                            ],
                            selected: {_showAnnotated},
                            onSelectionChanged: (s) {
                              _showAnnotated = s.first;
                              _init();
                            },
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Text('Playback speed', style: TextStyle(color: Colors.white70)),
                        const SizedBox(height: 8),
                        SegmentedButton<double>(
                          segments: const [
                            ButtonSegment(value: 0.25, label: Text('0.25×')),
                            ButtonSegment(value: 0.5, label: Text('0.5×')),
                            ButtonSegment(value: 1.0, label: Text('1×')),
                          ],
                          selected: {_speed},
                          onSelectionChanged: (s) => _setSpeed(s.first),
                        ),
                        if (video != null) ...[
                          const SizedBox(height: 20),
                          InfoRow('File size', Fmt.fileSize(video.fileSize)),
                          InfoRow('Uploaded', Fmt.dateTime(video.createdAt)),
                          InfoRow('Type', video.contentType ?? 'video'),
                        ],
                      ]),
                    ),
                  ],
                ),
    );
  }
}
