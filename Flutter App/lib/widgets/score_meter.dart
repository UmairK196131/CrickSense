import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Circular 0-100 gauge for the Delivery Quality and Wicket Threat scores.
class ScoreMeter extends StatelessWidget {
  const ScoreMeter({super.key, required this.label, required this.value, this.caption, this.size = 104});

  final String label;
  final double? value;
  final String? caption;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forScore(value);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (value ?? 0) / 100),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              painter: _RingPainter(progress: t, color: color),
              child: Center(
                child: Text(
                  value == null ? '-' : value!.toStringAsFixed(0),
                  style: TextStyle(fontSize: size * 0.28, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        if (caption != null) Text(caption!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    canvas.drawArc(arcRect, 0, math.pi * 2, false, Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke);
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * progress, false, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress || old.color != color;
}
