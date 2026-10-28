import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/delivery.dart';

class PitchMapWidget extends StatefulWidget {
  final double pitchX; // Lateral distance from middle stump in meters (-1.5 to +1.5)
  final double pitchY; // Longitudinal distance from batting stumps in meters (0 to 12+)
  final String lengthClassification;
  final String lineClassification;
  final List<Delivery>? clusterDeliveries; // Optional cluster for multi-ball display
  final double height;

  const PitchMapWidget({
    super.key,
    required this.pitchX,
    required this.pitchY,
    required this.lengthClassification,
    required this.lineClassification,
    this.clusterDeliveries,
    this.height = 360,
  });

  @override
  State<PitchMapWidget> createState() => _PitchMapWidgetState();
}

class _PitchMapWidgetState extends State<PitchMapWidget> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _showTooltip = true;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Interactive Canvas Container
        GestureDetector(
          onTap: () {
            setState(() {
              _showTooltip = !_showTooltip;
            });
          },
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: const Color(0xFF0F1726),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: CrickSenseColors.border, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  // Custom Painter for Pitch & Zones
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, _) {
                      return CustomPaint(
                        size: Size.infinite,
                        painter: PitchMapPainter(
                          pitchX: widget.pitchX,
                          pitchY: widget.pitchY,
                          pulseValue: _pulseAnimation.value,
                          clusterDeliveries: widget.clusterDeliveries,
                        ),
                      );
                    },
                  ),

                  // Header Overlay: Orientation guide
                  Positioned(
                    top: 12,
                    left: 16,
                    right: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: CrickSenseColors.border),
                          ),
                          child: const Text(
                            '← OFF SIDE',
                            style: TextStyle(
                              color: CrickSenseColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: CrickSenseColors.primaryGreen.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: CrickSenseColors.primaryGreen,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'BATTING END (TOP)',
                                style: TextStyle(
                                  color: CrickSenseColors.textPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: CrickSenseColors.border),
                          ),
                          child: const Text(
                            'LEG SIDE →',
                            style: TextStyle(
                              color: CrickSenseColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Interactive Telemetry Tooltip
                  if (_showTooltip)
                    Positioned(
                      bottom: 12,
                      left: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: CrickSenseColors.surfaceCard.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: CrickSenseColors.primaryGreen.withValues(alpha: 0.6),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: CrickSenseColors.cricketRed,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.touch_app, size: 14, color: Colors.white),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${widget.pitchY.toStringAsFixed(2)}m from stumps',
                                        style: const TextStyle(
                                          color: CrickSenseColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      _buildZoneBadge(widget.lengthClassification),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatLineDescription(widget.pitchX),
                                    style: const TextStyle(
                                      color: CrickSenseColors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 16, color: CrickSenseColors.textSecondary),
                              onPressed: () {
                                setState(() {
                                  _showTooltip = false;
                                });
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Zone Legend
        _buildZoneLegend(),
      ],
    );
  }

  Widget _buildZoneBadge(String classification) {
    Color color = CrickSenseColors.zoneGoodLength;
    final lower = classification.toLowerCase();
    if (lower.contains('yorker')) {
      color = CrickSenseColors.zoneYorker;
    } else if (lower.contains('full')) {
      color = CrickSenseColors.zoneFull;
    } else if (lower.contains('short')) {
      color = CrickSenseColors.zoneShort;
    } else if (lower.contains('bouncer')) {
      color = CrickSenseColors.zoneBouncer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        classification.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _formatLineDescription(double pitchX) {
    final absX = pitchX.abs();
    if (absX < 0.05) return 'Pitched inline with Middle Stump (0.00m)';
    if (pitchX > 0) {
      if (absX <= 0.15) return '${(absX * 100).toStringAsFixed(0)}cm Outside Off (Off-stump channel)';
      return '${absX.toStringAsFixed(2)}m Outside Off (4th / 5th Stump corridor)';
    } else {
      if (absX <= 0.15) return '${(absX * 100).toStringAsFixed(0)}cm On Leg Stump';
      return '${absX.toStringAsFixed(2)}m Down Leg Side';
    }
  }

  Widget _buildZoneLegend() {
    final zones = [
      {'name': 'Yorker (0-2m)', 'color': CrickSenseColors.zoneYorker},
      {'name': 'Full (2-4m)', 'color': CrickSenseColors.zoneFull},
      {'name': 'Good (4-6.5m)', 'color': CrickSenseColors.zoneGoodLength, 'highlight': true},
      {'name': 'Short (6.5-8.5m)', 'color': CrickSenseColors.zoneShort},
      {'name': 'Bouncer (>8.5m)', 'color': CrickSenseColors.zoneBouncer},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: zones.map((z) {
          final color = z['color'] as Color;
          final isTarget = z['highlight'] == true;
          return Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isTarget
                  ? color.withValues(alpha: 0.18)
                  : CrickSenseColors.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isTarget ? color : CrickSenseColors.border,
                width: isTarget ? 1.2 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  z['name'] as String,
                  style: TextStyle(
                    color: isTarget ? color : CrickSenseColors.textSecondary,
                    fontSize: 10,
                    fontWeight: isTarget ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class PitchMapPainter extends CustomPainter {
  final double pitchX;
  final double pitchY;
  final double pulseValue;
  final List<Delivery>? clusterDeliveries;

  PitchMapPainter({
    required this.pitchX,
    required this.pitchY,
    required this.pulseValue,
    this.clusterDeliveries,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Top-down pitch geometry
    // Y=0.0m is at the batting stumps (top of canvas)
    // Max visible longitudinal depth: Y = 11.5 meters
    const double maxLongitudinalMeters = 11.5;
    const double pitchWidthMeters = 3.05; // ICC standard full width

    const double paddingTop = 44.0;
    const double paddingBottom = 20.0;
    const double paddingSide = 40.0;

    final pitchRect = Rect.fromLTWH(
      paddingSide,
      paddingTop,
      size.width - (paddingSide * 2),
      size.height - paddingTop - paddingBottom,
    );

    // 1. Draw Turf & Central Clay Surface
    _drawPitchBase(canvas, pitchRect);

    // 2. Draw Horizontal Length Zones
    _drawLengthZones(canvas, pitchRect, maxLongitudinalMeters);

    // 3. Draw Creases & Wickets at Batting End
    _drawCreasesAndStumps(canvas, pitchRect, maxLongitudinalMeters);

    // 4. Draw Longitudinal Distance Labels along the side
    _drawDistanceLabels(canvas, pitchRect, maxLongitudinalMeters);

    // 5. Draw Delivery Cluster (if available)
    if (clusterDeliveries != null && clusterDeliveries!.isNotEmpty) {
      _drawDeliveryCluster(canvas, pitchRect, pitchWidthMeters, maxLongitudinalMeters);
    }

    // 6. Draw Current Delivery Bounce Point with Pulse
    _drawBouncePoint(canvas, pitchRect, pitchWidthMeters, maxLongitudinalMeters);
  }

  void _drawPitchBase(Canvas canvas, Rect rect) {
    // Subtle turf gradient
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1E2838),
          Color(0xFF17202E),
        ],
      ).createShader(rect);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      basePaint,
    );

    // Central pitch clay corridor (approx 2.44m wide)
    final clayCorridorRect = Rect.fromCenter(
      center: rect.center,
      width: rect.width * 0.82,
      height: rect.height,
    );

    final clayPaint = Paint()
      ..color = const Color(0xFF283446).withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;

    canvas.drawRect(clayCorridorRect, clayPaint);

    // Pitch border
    final borderPaint = Paint()
      ..color = const Color(0xFF374151)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      borderPaint,
    );

    // Middle Stump center longitudinal line
    final centerLinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1.0;

    canvas.drawLine(
      Offset(rect.center.dx, rect.top),
      Offset(rect.center.dx, rect.bottom),
      centerLinePaint,
    );
  }

  void _drawLengthZones(Canvas canvas, Rect rect, double maxMeters) {
    // Zone boundaries in meters from batting stumps:
    // Yorker: 0 to 2m
    // Full: 2 to 4m
    // Good Length: 4 to 6.5m (Prime Target)
    // Short: 6.5 to 8.5m
    // Bouncer: 8.5 to max
    final zones = [
      {'start': 0.0, 'end': 2.0, 'color': CrickSenseColors.zoneYorker, 'alpha': 0.12},
      {'start': 2.0, 'end': 4.0, 'color': CrickSenseColors.zoneFull, 'alpha': 0.12},
      {'start': 4.0, 'end': 6.5, 'color': CrickSenseColors.zoneGoodLength, 'alpha': 0.22, 'target': true},
      {'start': 6.5, 'end': 8.5, 'color': CrickSenseColors.zoneShort, 'alpha': 0.12},
      {'start': 8.5, 'end': maxMeters, 'color': CrickSenseColors.zoneBouncer, 'alpha': 0.12},
    ];

    for (final zone in zones) {
      final startM = zone['start'] as double;
      final endM = math.min(zone['end'] as double, maxMeters);
      final color = zone['color'] as Color;
      final alpha = zone['alpha'] as double;
      final isTarget = zone['target'] == true;

      final topY = rect.top + (startM / maxMeters) * rect.height;
      final bottomY = rect.top + (endM / maxMeters) * rect.height;
      final zoneRect = Rect.fromLTRB(rect.left, topY, rect.right, bottomY);

      final zonePaint = Paint()
        ..color = color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;
      canvas.drawRect(zoneRect, zonePaint);

      // Target Good Length corridor highlight border
      if (isTarget) {
        final targetBorder = Paint()
          ..color = CrickSenseColors.primaryGreen.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        canvas.drawRect(zoneRect, targetBorder);
      }

      // Horizontal separator line
      final sepPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.15)
        ..strokeWidth = 0.8;
      canvas.drawLine(Offset(rect.left, bottomY), Offset(rect.right, bottomY), sepPaint);
    }
  }

  void _drawCreasesAndStumps(Canvas canvas, Rect rect, double maxMeters) {
    final creasePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 1.8;

    // Batting Crease line at Y = 0 (top line of pitch)
    canvas.drawLine(
      Offset(rect.left - 8, rect.top),
      Offset(rect.right + 8, rect.top),
      creasePaint,
    );

    // Popping Crease line at Y = 1.22m
    final poppingY = rect.top + (1.22 / maxMeters) * rect.height;
    final poppingPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(rect.left - 4, poppingY),
      Offset(rect.right + 4, poppingY),
      poppingPaint,
    );

    // 3 Stumps (Off, Middle, Leg) at Y = 0.0
    // ICC stumps width = 22.86 cm
    final centerX = rect.center.dx;
    const stumpRadius = 3.0;
    const stumpSpacing = 7.0;

    final stumpPaint = Paint()
      ..color = const Color(0xFFFDE68A) // Natural wood/ivory
      ..style = PaintingStyle.fill;

    final stumpOutline = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // Off Stump, Middle Stump, Leg Stump
    for (int i = -1; i <= 1; i++) {
      final sx = centerX + (i * stumpSpacing);
      final sy = rect.top - 1;
      canvas.drawCircle(Offset(sx, sy), stumpRadius, stumpPaint);
      canvas.drawCircle(Offset(sx, sy), stumpRadius, stumpOutline);
    }

    // Bails spanning the stumps
    final bailsPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 1.8;
    canvas.drawLine(
      Offset(centerX - stumpSpacing - 2, rect.top - 1),
      Offset(centerX + stumpSpacing + 2, rect.top - 1),
      bailsPaint,
    );
  }

  void _drawDistanceLabels(Canvas canvas, Rect rect, double maxMeters) {
    final markers = [2.0, 4.0, 6.5, 8.5, 10.0];
    const textStyle = TextStyle(
      color: CrickSenseColors.textSecondary,
      fontSize: 8.5,
      fontWeight: FontWeight.w600,
    );

    for (final m in markers) {
      if (m > maxMeters) continue;
      final y = rect.top + (m / maxMeters) * rect.height;

      final textSpan = TextSpan(text: '${m.toStringAsFixed(m % 1 == 0 ? 0 : 1)}m', style: textStyle);
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      // Draw on the right side margin
      textPainter.paint(canvas, Offset(rect.right + 4, y - (textPainter.height / 2)));
    }
  }

  void _drawBouncePoint(
    Canvas canvas,
    Rect rect,
    double pitchWidthMeters,
    double maxMeters,
  ) {
    // Map pitchX (lateral) and pitchY (longitudinal):
    // pitchX = 0 -> center of pitch
    // pitchX > 0 -> outside off (left side of bowler's view, or positive lateral)
    // Note: For bowler looking at batsman: Off-side is to the LEFT.
    // pitchX in meters (-1.5 to +1.5)
    final clampedY = pitchY.clamp(0.0, maxMeters);
    final clampedX = pitchX.clamp(-1.4, 1.4);

    final pixelY = rect.top + (clampedY / maxMeters) * rect.height;
    // Map lateral X: pitchX > 0 goes to the left (Off side)
    final pixelX = rect.center.dx - (clampedX / (pitchWidthMeters / 2)) * (rect.width / 2);

    final center = Offset(pixelX, pixelY);

    // 1. Pulsing halo ring
    final haloRadius = 10.0 + (pulseValue * 8.0);
    final haloPaint = Paint()
      ..color = CrickSenseColors.cricketRed.withValues(alpha: 0.35 * (1.0 - (pulseValue * 0.4)))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, haloRadius, haloPaint);

    final haloRingPaint = Paint()
      ..color = CrickSenseColors.cricketRed.withValues(alpha: 0.6 * (1.0 - pulseValue))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, haloRadius, haloRingPaint);

    // 2. Ball shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(center.translate(1, 2), 6.0, shadowPaint);

    // 3. Core Cricket Ball (Red)
    final ballPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.3),
        colors: [
          Color(0xFFF87171),
          CrickSenseColors.cricketRed,
          Color(0xFF991B1B),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 6.5));
    canvas.drawCircle(center, 6.5, ballPaint);

    // 4. White ball seam diagonal
    final seamPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      center.translate(-3.5, 3.5),
      center.translate(3.5, -3.5),
      seamPaint,
    );
  }

  void _drawDeliveryCluster(
    Canvas canvas,
    Rect rect,
    double pitchWidthMeters,
    double maxMeters,
  ) {
    for (final d in clusterDeliveries!) {
      final clampedY = d.pitchY.clamp(0.0, maxMeters);
      final clampedX = d.pitchX.clamp(-1.4, 1.4);
      final pixelY = rect.top + (clampedY / maxMeters) * rect.height;
      final pixelX = rect.center.dx - (clampedX / (pitchWidthMeters / 2)) * (rect.width / 2);

      final center = Offset(pixelX, pixelY);

      // Ghost marker for previous deliveries
      final ghostPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, 4.0, ghostPaint);

      final ringPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawCircle(center, 4.0, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PitchMapPainter oldDelegate) {
    return oldDelegate.pitchX != pitchX ||
        oldDelegate.pitchY != pitchY ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.clusterDeliveries != clusterDeliveries;
  }
}
