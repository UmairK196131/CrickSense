import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../services/video_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/upload_dialog.dart';
import '../deliveries/delivery_form_screen.dart';
import 'video_player_screen.dart';

/// Records a bowling video with the phone camera and optionally triggers AI ball tracking.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  CameraController? _controller;
  String? _error;
  bool _permissionDenied = false;
  bool _recording = false;
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setup();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  /// Release the camera when the app goes to the background and reopen it after.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (state == AppLifecycleState.inactive && controller != null && controller.value.isInitialized) {
      if (_recording) return; // keep recording (e.g. a notification shade was pulled down)
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed && _controller == null && _cameras.isNotEmpty) {
      _open(_cameras[_cameraIndex]);
    }
  }

  Future<void> _setup() async {
    setState(() {
      _error = null;
      _permissionDenied = false;
    });
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      setState(() => _permissionDenied = true);
      return;
    }
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _error = 'No camera was found on this device.');
        return;
      }
      final back = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _cameraIndex = back >= 0 ? back : 0;
      await _open(_cameras[_cameraIndex]);
    } on CameraException catch (e) {
      setState(() => _error = 'Camera error: ${e.description ?? e.code}');
    }
  }

  Future<void> _open(CameraDescription camera) async {
    final old = _controller;
    _controller = null;
    await old?.dispose();
    // enableAudio: false -> no microphone permission is needed.
    final controller = CameraController(camera, ResolutionPreset.high, enableAudio: false);
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } on CameraException catch (e) {
      await controller.dispose();
      final denied = e.code.contains('AccessDenied') || e.code.contains('AccessRestricted');
      if (mounted) {
        setState(() {
          _permissionDenied = denied;
          _error = denied ? null : 'Could not open the camera: ${e.description ?? e.code}';
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _recording) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _open(_cameras[_cameraIndex]);
  }

  Future<void> _start() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || c.value.isRecordingVideo) return;
    try {
      await c.startVideoRecording();
      setState(() {
        _recording = true;
        _seconds = 0;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
    } on CameraException catch (e) {
      if (mounted) showMessage(context, 'Could not start recording: ${e.description ?? e.code}', error: true);
    }
  }

  Future<void> _stop() async {
    final c = _controller;
    if (c == null || !c.value.isRecordingVideo) return;
    _timer?.cancel();
    try {
      final file = await c.stopVideoRecording();
      setState(() => _recording = false);
      final saved = await _saveToAppFolder(file);
      if (mounted) await _afterRecording(saved);
    } on CameraException catch (e) {
      setState(() => _recording = false);
      if (mounted) showMessage(context, 'Could not save the recording: ${e.description ?? e.code}', error: true);
    }
  }

  /// Keep a copy of every recording in the app's documents folder.
  Future<File> _saveToAppFolder(XFile file) async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/cricksense_videos');
    await dir.create(recursive: true);
    final ext = file.path.contains('.') ? file.path.split('.').last : 'mp4';
    final name = 'session${widget.sessionId}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    return File(file.path).copy('${dir.path}/$name');
  }

  Future<void> _afterRecording(File file) async {
    final size = await file.length();
    if (!mounted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Recording saved on this phone', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
              subtitle: Text('${Fmt.duration(_seconds)} · ${Fmt.fileSize(size)}'),
            ),
            ListTile(leading: const Icon(Icons.play_circle_outline), title: const Text('Preview'), onTap: () => Navigator.pop(context, 'preview')),
            ListTile(leading: const Icon(Icons.auto_awesome, color: AppColors.green), title: const Text('Upload & analyze with AI (Ball Tracking)'), onTap: () => Navigator.pop(context, 'analyze')),
            ListTile(leading: const Icon(Icons.cloud_upload_outlined), title: const Text('Upload to session only'), onTap: () => Navigator.pop(context, 'upload')),
            ListTile(leading: const Icon(Icons.phone_android), title: const Text('Keep on phone only'), onTap: () => Navigator.pop(context, 'keep')),
            ListTile(leading: const Icon(Icons.delete_outline, color: AppColors.red), title: const Text('Discard'), onTap: () => Navigator.pop(context, 'discard')),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'preview':
        await Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen.local(path: file.path)));
        if (mounted) await _afterRecording(file);
      case 'analyze':
        final name = file.path.split('/').last;
        final uploaded = await uploadVideoWithProgress(context, sessionId: widget.sessionId, path: file.path, fileName: name);
        if (uploaded == null || !mounted) return;
        final analysis = await analyzeVideoWithProgress(context, videoId: uploaded.id);
        if (analysis == null || !mounted) return;
        final videos = await context.read<VideoService>().list(widget.sessionId);
        if (!mounted) return;
        if (!analysis.ballDetected) {
          showMessage(context, analysis.message, error: true);
        }
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DeliveryFormScreen(
              sessionId: widget.sessionId,
              videos: videos,
              initialAnalysis: analysis,
            ),
          ),
        );
      case 'upload':
        final name = file.path.split('/').last;
        await uploadVideoWithProgress(context, sessionId: widget.sessionId, path: file.path, fileName: name);
      case 'discard':
        await file.delete();
        if (mounted) showMessage(context, 'Recording discarded.');
      default:
        if (mounted) showMessage(context, 'Saved on this phone: ${file.path.split('/').last}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Record bowling video'),
        actions: [
          if (_cameras.length > 1)
            IconButton(tooltip: 'Switch camera', onPressed: _recording ? null : _switchCamera, icon: const Icon(Icons.cameraswitch_outlined)),
        ],
      ),
      body: _permissionDenied
          ? EmptyState(
              icon: Icons.no_photography_outlined,
              title: 'Camera permission needed',
              message: 'Allow camera access to record bowling videos. You can still pick an existing video from the gallery.',
              action: Wrap(spacing: 10, children: [
                const OutlinedButton(onPressed: openAppSettings, child: Text('Open settings')),
                FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(100, 48)), onPressed: _setup, child: const Text('Try again')),
              ]),
            )
          : _error != null
              ? EmptyState(icon: Icons.videocam_off_outlined, title: 'Camera unavailable', message: _error, action: OutlinedButton(onPressed: _setup, child: const Text('Retry')))
              : (c == null || !c.value.isInitialized)
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Center(child: CameraPreview(c)),
                              Positioned(
                                top: 12,
                                left: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(color: _recording ? AppColors.red : Colors.black54, borderRadius: BorderRadius.circular(8)),
                                  child: Text(_recording ? '● REC ${Fmt.duration(_seconds)}' : 'Ready', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          color: Colors.black,
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                          child: Column(children: [
                            const Text(
                              'Tip: place the phone steady on a tripod behind the bowler or stumps for accurate AI ball tracking.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 16),
                            GestureDetector(
                              onTap: _recording ? _stop : _start,
                              child: Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                                padding: const EdgeInsets.all(6),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  decoration: BoxDecoration(
                                    color: AppColors.red,
                                    borderRadius: BorderRadius.circular(_recording ? 8 : 40),
                                  ),
                                  margin: EdgeInsets.all(_recording ? 14 : 0),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(_recording ? 'Tap to stop' : 'Tap to record', style: const TextStyle(color: Colors.white70)),
                          ]),
                        ),
                      ],
                    ),
    );
  }
}
