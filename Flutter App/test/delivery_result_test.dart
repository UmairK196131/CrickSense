import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricksense/core/theme.dart';
import 'package:cricksense/models/delivery.dart';
import 'package:cricksense/models/ai_feedback.dart';
import 'package:cricksense/widgets/speed_badge.dart';
import 'package:cricksense/widgets/ai_coach_card.dart';
import 'package:cricksense/widgets/pitch_map_canvas.dart';
import 'package:cricksense/screens/delivery_result_screen.dart';

void main() {
  const testFeedback = AiFeedback(
    deliveryId: 101,
    coachingTip: 'Ideal seam presentation. The ball pitched in the channel of uncertainty.',
    drillRecommendation: 'Repeat release drills from the same delivery stride.',
    flawDetected: 'Slight early wrist release',
    ruleFindings: ['good_length', 'fourth_stump_channel'],
  );

  final testDelivery = Delivery(
    id: 101,
    sessionId: 1,
    deliveryNumber: 3,
    releaseSpeedKph: 132.4,
    releaseSpeedMph: 82.3,
    pitchX: 0.18,
    pitchY: 5.2,
    lineClassification: 'outside_off',
    lengthClassification: 'good_length',
    swingDeviationDeg: 1.8,
    createdAt: DateTime.now(),
    feedback: testFeedback,
  );

  Widget wrapWithTheme(Widget child) {
    return MaterialApp(
      theme: CrickSenseTheme.darkTheme,
      home: Scaffold(body: child),
    );
  }

  group('SpeedBadge Widget Tests', () {
    testWidgets('renders release speed in km/h and mph', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const SpeedBadge(
            speedKph: 138.5,
            speedMph: 86.1,
            swingDeviationDeg: 2.1,
          ),
        ),
      );

      expect(find.text('138.5'), findsOneWidget);
      expect(find.text('KM/H'), findsOneWidget);
      expect(find.text('•  86.1 mph'), findsOneWidget);
      expect(find.text('EXPRESS FAST'), findsOneWidget);
    });

    testWidgets('renders correct pace tiers for different velocities', (tester) async {
      expect(PaceTier.fromKph(140.0), PaceTier.expressFast);
      expect(PaceTier.fromKph(128.0), PaceTier.fastMedium);
      expect(PaceTier.fromKph(115.0), PaceTier.mediumPace);
      expect(PaceTier.fromKph(85.0), PaceTier.spinOrSlow);
    });
  });

  group('AiCoachCard Widget Tests', () {
    testWidgets('displays coaching tip, detected flaw, and drill', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const AiCoachCard(feedback: testFeedback),
        ),
      );

      expect(find.text('AI COACH INSIGHT'), findsOneWidget);
      expect(find.textContaining('Ideal seam presentation'), findsOneWidget);
      expect(find.text('TECHNIQUE FLAW DETECTED'), findsOneWidget);
      expect(find.text('Slight early wrist release'), findsOneWidget);
      expect(find.text('RECOMMENDED DRILL'), findsOneWidget);
      expect(find.textContaining('Repeat release drills'), findsOneWidget);
      expect(find.text('GOOD LENGTH'), findsOneWidget);
    });
  });

  group('PitchMapWidget Tests', () {
    testWidgets('renders pitch canvas and interactive tooltip', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const PitchMapWidget(
            pitchX: 0.18,
            pitchY: 5.2,
            lengthClassification: 'good_length',
            lineClassification: 'outside_off',
          ),
        ),
      );

      // Verify header guides
      expect(find.text('← OFF SIDE'), findsOneWidget);
      expect(find.text('LEG SIDE →'), findsOneWidget);
      expect(find.text('BATTING END (TOP)'), findsOneWidget);

      // Verify legend contains pitch zones
      expect(find.text('Good (4-6.5m)'), findsOneWidget);
      expect(find.text('Yorker (0-2m)'), findsOneWidget);
      expect(find.text('Full (2-4m)'), findsOneWidget);

      // Verify interactive tooltip initially visible
      expect(find.textContaining('5.20m from stumps'), findsOneWidget);

      // Tap on canvas to toggle tooltip
      await tester.tap(find.byType(CustomPaint).first);
      await tester.pump();
    });
  });

  group('DeliveryResultScreen Integration Tests', () {
    testWidgets('renders complete delivery results breakdown screen', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CrickSenseTheme.darkTheme,
          home: DeliveryResultScreen(delivery: testDelivery),
        ),
      );

      // Verify Top Bar
      expect(find.text('Delivery #3'), findsOneWidget);
      expect(find.text('ANALYZED'), findsOneWidget);

      // Verify Speed Badge
      expect(find.text('132.4'), findsOneWidget);
      expect(find.text('KM/H'), findsOneWidget);
      expect(find.text('FAST-MEDIUM'), findsOneWidget);

      // Verify Classification Tags
      expect(find.text('GOOD LENGTH'), findsWidgets);
      expect(find.text('OUTSIDE OFF'), findsOneWidget);

      // Verify Pitch Map Section
      expect(find.text('2D PITCH LANDING ZONE'), findsOneWidget);
      expect(find.byType(PitchMapWidget), findsOneWidget);

      // Verify Telemetry Grid
      expect(find.text('PRECISION TELEMETRY'), findsOneWidget);
      expect(find.text('DISTANCE FROM WICKETS'), findsOneWidget);
      expect(find.text('5.20 m'), findsOneWidget);

      // Verify AI Coach Card
      expect(find.text('AI COACH INSIGHT'), findsOneWidget);
      expect(find.textContaining('Ideal seam presentation'), findsOneWidget);

      // Verify Action Buttons
      expect(find.text('Record Next Delivery'), findsOneWidget);
      expect(find.text('Back to Dashboard'), findsOneWidget);
    });
  });
}
