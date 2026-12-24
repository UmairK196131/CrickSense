import 'package:flutter/material.dart';

import '../core/pitch_zones.dart';
import '../theme/app_colors.dart';

/// Top-down cricket pitch. Tap where the ball pitched to record the location.
///
/// The batter's stumps are at the top. Only the first 14 m are shown because
/// deliveries do not pitch further from the batter than that.
class PitchPicker extends StatelessWidget {
  const PitchPicker({super.key, this.x, this.y, this.onChanged, this.height = 360, this.otherPoints = const []});

  /// Normalised coordinates (see [PitchZones]). Null = nothing selected.
  final double? x;
  final double? y;
  final void Function(double x, double y)? onChanged;
  final double height;

  /// Faded dots, e.g. the other deliveries of the session.
  final List<Offset> otherPoints;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth.clamp(0.0, 320.0);
      final size = Size(width, height);
      void handle(Offset local) {
        if (onChanged == null) return;
        final nx = (local.dx / size.width).clamp(0.0, 1.0);
        final visibleY = (local.dy / size.height).clamp(0.0, 1.0);
        onChanged!(double.parse(nx.toStringAsFixed(3)), double.parse((visibleY * PitchZones.visibleFraction).toStringAsFixed(3)));
      }

      return Center(
        child: GestureDetector(
          onTapDown: (d) => handle(d.localPosition),
          onPanUpdate: (d) => handle(d.localPosition),
          child: CustomPaint(size: size, painter: _PitchPainter(x: x, y: y, others: otherPoints)),
        ),
      );
    });
  }
}

class _PitchPainter extends CustomPainter {
  _PitchPainter({this.x, this.y, required this.others});

  final double? x;
  final double? y;
  final List<Offset> others;

  double _py(double metres, Size size) => metres / PitchZones.visibleLengthM * size.height;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14));
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF6E6142));

    final labelStyle = TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 9, fontWeight: FontWeight.w700);
    for (var i = 0; i < PitchZones.lengthBands.length; i++) {
      final band = PitchZones.lengthBands[i];
      final top = _py(band.$2, size);
      final bottom = _py(band.$3.clamp(0, PitchZones.visibleLengthM).toDouble(), size);
      final isGood = band.$1 == 'Good Length';
      canvas.drawRect(
        Rect.fromLTRB(0, top, size.width, bottom),
        Paint()..color = isGood ? AppColors.green.withValues(alpha: 0.28) : Colors.black.withValues(alpha: i.isEven ? 0.06 : 0.16),
      );
      canvas.drawLine(Offset(0, top), Offset(size.width, top), Paint()
        ..color = Colors.white24
        ..strokeWidth = 1);
      final tp = TextPainter(text: TextSpan(text: band.$1.toUpperCase(), style: labelStyle), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(size.width - tp.width - 6, (top + bottom) / 2 - tp.height / 2));
    }

    // stump-to-stump corridor and line markers
    final stumpHalf = 0.1143 / PitchZones.pitchWidthM * size.width;
    canvas.drawRect(Rect.fromLTRB(size.width / 2 - stumpHalf, 0, size.width / 2 + stumpHalf, size.height), Paint()..color = Colors.white.withValues(alpha: 0.07));
    // popping crease (1.22 m)
    canvas.drawLine(Offset(0, _py(1.22, size)), Offset(size.width, _py(1.22, size)), Paint()
      ..color = Colors.white70
      ..strokeWidth = 2);
    // stumps
    for (final dx in [-1, 0, 1]) {
      final cx = size.width / 2 + dx * stumpHalf * 0.85;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, 5), width: 4, height: 10), const Radius.circular(2)), Paint()..color = Colors.white);
    }
    final off = TextPainter(text: TextSpan(text: 'OFF', style: labelStyle), textDirection: TextDirection.ltr)..layout();
    off.paint(canvas, Offset(6, size.height - off.height - 6));
    final leg = TextPainter(text: TextSpan(text: 'LEG', style: labelStyle), textDirection: TextDirection.ltr)..layout();
    leg.paint(canvas, Offset(size.width / 2 + stumpHalf + 6, size.height - leg.height - 6));

    for (final p in others) {
      canvas.drawCircle(_toCanvas(p.dx, p.dy, size), 4, Paint()..color = Colors.white.withValues(alpha: 0.35));
    }
    if (x != null && y != null) {
      final c = _toCanvas(x!, y!, size);
      canvas.drawCircle(c, 13, Paint()..color = AppColors.green.withValues(alpha: 0.3));
      canvas.drawCircle(c, 7, Paint()..color = AppColors.green);
      canvas.drawCircle(c, 7, Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    canvas.restore();
    canvas.drawRRect(rrect, Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke);
  }

  Offset _toCanvas(double nx, double ny, Size size) =>
      Offset(nx * size.width, (ny / PitchZones.visibleFraction).clamp(0.0, 1.0) * size.height);

  @override
  bool shouldRepaint(covariant _PitchPainter old) => old.x != x || old.y != y || old.others != others;
}
