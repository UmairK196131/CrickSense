import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The CrickSense wordmark with a small ball mark.
class CsLogo extends StatelessWidget {
  const CsLogo({super.key, this.size = 26, this.showBall = true});

  final double size;
  final bool showBall;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showBall) ...[BallMark(size: size * 0.9), SizedBox(width: size * 0.3)],
        Text.rich(
          const TextSpan(children: [
            TextSpan(text: 'Crick', style: TextStyle(color: AppColors.textPrimary)),
            TextSpan(text: 'Sense', style: TextStyle(color: AppColors.green)),
          ]),
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, letterSpacing: -0.5, height: 1),
        ),
      ],
    );
  }
}

class BallMark extends StatelessWidget {
  const BallMark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _BallPainter());
}

class _BallPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c, r, Paint()..color = AppColors.green);
    final seam = Paint()
      ..color = AppColors.background
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.06;
    final left = Path()
      ..moveTo(r * 0.55, r * 0.35)
      ..quadraticBezierTo(r * 0.95, r, r * 0.55, r * 1.65);
    final right = Path()
      ..moveTo(r * 1.45, r * 0.35)
      ..quadraticBezierTo(r * 1.05, r, r * 1.45, r * 1.65);
    canvas.drawPath(left, seam);
    canvas.drawPath(right, seam);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
