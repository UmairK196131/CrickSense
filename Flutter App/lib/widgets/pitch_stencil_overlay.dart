import 'package:flutter/material.dart';
import '../core/theme.dart';

class PitchStencilOverlay extends StatelessWidget {
  const PitchStencilOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _PitchStencilPainter(),
          ),
          // Top Guidance Header
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CrickSenseColors.border.withValues(alpha: 0.8)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.camera_alt_outlined, color: CrickSenseColors.primaryGreen, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tripod Behind Stumps (~1.2m Height) • Keep Level',
                      style: TextStyle(
                        color: CrickSenseColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.check_circle_outline, color: CrickSenseColors.primaryGreen, size: 18),
                ],
              ),
            ),
          ),
          // Center Stumps Target Indicator
          Positioned(
            top: MediaQuery.of(context).size.height * 0.32,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: CrickSenseColors.cricketRed.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'ALIGN BATTING STUMPS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PitchStencilPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Pitch Corridor Perspective Lines
    final pitchLinePaint = Paint()
      ..color = CrickSenseColors.primaryGreen.withValues(alpha: 0.4)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final leftPath = Path()
      ..moveTo(w * 0.10, h * 0.88)
      ..lineTo(w * 0.36, h * 0.36);
    canvas.drawPath(leftPath, pitchLinePaint);

    final rightPath = Path()
      ..moveTo(w * 0.90, h * 0.88)
      ..lineTo(w * 0.64, h * 0.36);
    canvas.drawPath(rightPath, pitchLinePaint);

    // Batting Crease Line (Horizontal target)
    final creasePaint = Paint()
      ..color = CrickSenseColors.speedGold.withValues(alpha: 0.7)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(w * 0.34, h * 0.36),
      Offset(w * 0.66, h * 0.36),
      creasePaint,
    );

    // Stumps silhouette box
    final stumpsRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.38),
      width: w * 0.12,
      height: h * 0.05,
    );
    final stumpsPaint = Paint()
      ..color = CrickSenseColors.cricketRed.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(stumpsRect, const Radius.circular(4)),
      stumpsPaint,
    );

    // 3 Stumps Vertical Bars
    final barPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 2.0;

    canvas.drawLine(
      Offset(w * 0.47, h * 0.36),
      Offset(w * 0.47, h * 0.40),
      barPaint,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.36),
      Offset(w * 0.50, h * 0.40),
      barPaint,
    );
    canvas.drawLine(
      Offset(w * 0.53, h * 0.36),
      Offset(w * 0.53, h * 0.40),
      barPaint,
    );

    // Horizontal Leveling Guide Line
    final levelPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 1.0;

    canvas.drawLine(
      Offset(w * 0.2, h * 0.55),
      Offset(w * 0.8, h * 0.55),
      levelPaint,
    );

    // Center Crosshair
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.55),
      4.0,
      Paint()..color = CrickSenseColors.primaryGreen,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
