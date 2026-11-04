import 'package:flutter/material.dart';
import '../core/theme.dart';

class UploadProgressDialog extends StatelessWidget {
  final double progress;
  final String statusMessage;

  const UploadProgressDialog({
    super.key,
    required this.progress,
    required this.statusMessage,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).toInt();

    return PopScope(
      canPop: false, // Prevent dismissing during analysis
      child: Dialog(
        backgroundColor: CrickSenseColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: CrickSenseColors.border, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Circular Indicator with Percentage
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: CircularProgressIndicator(
                      value: progress > 0 ? progress : null,
                      strokeWidth: 6,
                      backgroundColor: CrickSenseColors.surfaceElevated,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        CrickSenseColors.primaryGreen,
                      ),
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: const TextStyle(
                      color: CrickSenseColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Processing Delivery',
                style: TextStyle(
                  color: CrickSenseColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              // Dynamic Step Message
              Text(
                statusMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: CrickSenseColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              // AI Subsystem Badges
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PipelineBadge(
                    label: 'YOLOv8',
                    isActive: progress >= 0.3,
                  ),
                  const SizedBox(width: 8),
                  _PipelineBadge(
                    label: 'Kalman Filter',
                    isActive: progress >= 0.6,
                  ),
                  const SizedBox(width: 8),
                  _PipelineBadge(
                    label: 'AI Coach',
                    isActive: progress >= 0.9,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PipelineBadge extends StatelessWidget {
  final String label;
  final bool isActive;

  const _PipelineBadge({
    required this.label,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive
            ? CrickSenseColors.primaryGreen.withValues(alpha: 0.15)
            : CrickSenseColors.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isActive
              ? CrickSenseColors.primaryGreen
              : CrickSenseColors.border,
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive
              ? CrickSenseColors.primaryGreen
              : CrickSenseColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
