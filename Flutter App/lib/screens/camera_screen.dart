import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/session_provider.dart';
import '../widgets/pitch_stencil_overlay.dart';
import '../widgets/upload_progress_dialog.dart';
import '../models/delivery.dart';
import 'delivery_result_screen.dart';

class CameraScreen extends StatefulWidget {
  final int? sessionId;

  const CameraScreen({super.key, this.sessionId});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _isRecording = false;
  int _recordingSeconds = 0;
  Timer? _recordingTimer;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        // Prefer back camera for bowling tracking
        final backCamera = _cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => _cameras.first,
        );

        _cameraController = CameraController(
          backCamera,
          ResolutionPreset.high,
          enableAudio: false,
        );

        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
    }
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (_isRecording) return;

    setState(() {
      _isRecording = true;
      _recordingSeconds = 0;
    });

    try {
      if (_cameraController != null && _cameraController!.value.isInitialized) {
        await _cameraController!.startVideoRecording();
      }

      // Record for 4 seconds (standard delivery window from run-up release to keeper)
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          _recordingSeconds++;
        });

        if (_recordingSeconds >= 4) {
          _stopRecording();
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isRecording = false);
      _recordingTimer?.cancel();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recording error: $e')),
      );
    }
  }

  Future<void> _stopRecording() async {
    _recordingTimer?.cancel();
    if (!_isRecording) return;

    String videoPath = 'simulated_delivery.mp4';

    try {
      if (_cameraController != null && _cameraController!.value.isRecordingVideo) {
        final video = await _cameraController!.stopVideoRecording();
        videoPath = video.path;
      }
    } catch (_) {
      videoPath = 'simulated_delivery.mp4';
    } finally {
      if (mounted) {
        setState(() {
          _isRecording = false;
        });
      }
    }

    if (mounted) {
      _processVideo(videoPath);
    }
  }

  Future<void> _pickVideoFromGallery() async {
    try {
      final XFile? file = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 10),
      );

      if (file != null && mounted) {
        _processVideo(file.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gallery pick error: $e')),
      );
    }
  }

  Future<void> _processVideo(String path) async {
    if (!mounted) return;
    final provider = Provider.of<SessionProvider>(context, listen: false);

    // Show Progress Modal
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Consumer<SessionProvider>(
        builder: (context, p, _) => UploadProgressDialog(
          progress: p.uploadProgress,
          statusMessage: p.uploadStatusMessage,
        ),
      ),
    );

    final Delivery? delivery = await provider.uploadDelivery(
      filePath: path,
      targetSessionId: widget.sessionId,
    );

    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop(); // Close dialog

      if (delivery != null) {
        _showDeliveryResultModal(delivery);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to analyze delivery video. Please retry.'),
            backgroundColor: CrickSenseColors.cricketRed,
          ),
        );
      }
    }
  }

  void _showDeliveryResultModal(Delivery delivery) {
    showModalBottomSheet(
      context: context,
      backgroundColor: CrickSenseColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: CrickSenseColors.primaryGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CrickSenseColors.primaryGreen),
                  ),
                  child: Text(
                    'DELIVERY #${delivery.deliveryNumber} ANALYZED',
                    style: const TextStyle(
                      color: CrickSenseColors.primaryGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: CrickSenseColors.textSecondary),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'RELEASE SPEED',
                        style: TextStyle(
                          color: CrickSenseColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        delivery.formattedSpeed,
                        style: const TextStyle(
                          color: CrickSenseColors.speedGold,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        delivery.formattedSpeedMph,
                        style: const TextStyle(
                          color: CrickSenseColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PITCH LOCATION',
                        style: TextStyle(
                          color: CrickSenseColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        delivery.formattedLength,
                        style: const TextStyle(
                          color: CrickSenseColors.primaryGreen,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        delivery.formattedLine,
                        style: const TextStyle(
                          color: CrickSenseColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (delivery.feedback != null) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CrickSenseColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CrickSenseColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🤖 ', style: TextStyle(fontSize: 16)),
                    Expanded(
                      child: Text(
                        delivery.feedback!.coachingTip,
                        style: const TextStyle(
                          color: CrickSenseColors.textPrimary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DeliveryResultScreen(delivery: delivery),
                    ),
                  );
                },
                icon: const Icon(Icons.analytics_outlined, size: 18),
                label: const Text('View 2D Pitch Map & AI Breakdown'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: CrickSenseColors.primaryGreen,
                  foregroundColor: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context); // Return to dashboard
                },
                child: const Text('Back to Dashboard'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live Camera Preview or Simulated Viewfinder
          if (_isCameraInitialized && _cameraController != null)
            CameraPreview(_cameraController!)
          else
            _SimulatedCameraView(),

          // Alignment HUD Overlay
          const PitchStencilOverlay(),

          // Top Action Bar
          Positioned(
            top: 48,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  backgroundColor: Colors.black.withValues(alpha: 0.6),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: CrickSenseColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isRecording
                              ? CrickSenseColors.cricketRed
                              : CrickSenseColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isRecording
                            ? 'RECORDING (${4 - _recordingSeconds}s)'
                            : 'CAMERA READY',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  backgroundColor: Colors.black.withValues(alpha: 0.6),
                  child: IconButton(
                    icon: const Icon(Icons.flash_off, color: Colors.white),
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),

          // Bottom Controls Bar
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Pick from Gallery
                  IconButton(
                    iconSize: 32,
                    icon: const Icon(Icons.photo_library_outlined, color: Colors.white),
                    onPressed: _isRecording ? null : _pickVideoFromGallery,
                    tooltip: 'Pick video from gallery',
                  ),

                  // Big Red Shutter Record Button
                  GestureDetector(
                    onTap: _isRecording ? _stopRecording : _startRecording,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        color: Colors.transparent,
                      ),
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: _isRecording ? 32 : 62,
                          height: _isRecording ? 32 : 62,
                          decoration: BoxDecoration(
                            color: CrickSenseColors.cricketRed,
                            borderRadius: BorderRadius.circular(
                              _isRecording ? 8 : 40,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Switch Camera / Info
                  IconButton(
                    iconSize: 32,
                    icon: const Icon(Icons.flip_camera_ios_outlined, color: Colors.white),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SimulatedCameraView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F172A),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam_outlined,
              size: 56,
              color: CrickSenseColors.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tripod Camera Viewfinder',
              style: TextStyle(
                color: CrickSenseColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tap Shutter or Gallery to analyze a delivery',
              style: TextStyle(
                color: CrickSenseColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
