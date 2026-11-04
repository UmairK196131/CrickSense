import '../models/user_profile.dart';
import '../models/session.dart';
import '../models/delivery.dart';
import '../models/ai_feedback.dart';

class MockData {
  static final UserProfile defaultUser = UserProfile(
    id: 1,
    fullName: 'Muhammad Umair',
    email: '55779@students.riphah.edu.pk',
    bowlingArm: 'Right-Arm',
    bowlingStyle: 'Fast',
  );

  static final List<Delivery> sampleDeliveries = [
    Delivery(
      id: 101,
      sessionId: 1,
      deliveryNumber: 1,
      status: DeliveryStatus.completed,
      releaseSpeedKph: 128.4,
      releaseSpeedMph: 79.8,
      pitchX: 0.18, // 18cm outside off
      pitchY: 5.2,  // 5.2m from stumps (Good length)
      lineClassification: 'outside_off',
      lengthClassification: 'good_length',
      swingDeviationDeg: 1.8,
      createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
      feedback: const AiFeedback(
        deliveryId: 101,
        coachingTip: 'Ideal seam presentation. The ball pitched in the channel of uncertainty (5.2m) with 1.8° deviation away from the right-hander.',
        drillRecommendation: 'Continue repeat-release drills from the same delivery stride.',
        ruleFindings: ['good_length', 'fourth_stump_channel', 'natural_deviation'],
      ),
    ),
    Delivery(
      id: 102,
      sessionId: 1,
      deliveryNumber: 2,
      status: DeliveryStatus.completed,
      releaseSpeedKph: 131.2,
      releaseSpeedMph: 81.5,
      pitchX: 0.05, // Just outside off
      pitchY: 4.8,  // 4.8m (Good length)
      lineClassification: 'off_stump',
      lengthClassification: 'good_length',
      swingDeviationDeg: 2.1,
      createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
      feedback: const AiFeedback(
        deliveryId: 102,
        coachingTip: 'Pitched on top of off-stump with great pace. Slight nip back into the right-hander.',
        drillRecommendation: 'Maintain upright wrist position at release point.',
        ruleFindings: ['good_length', 'top_of_off', 'high_pace'],
      ),
    ),
    Delivery(
      id: 103,
      sessionId: 1,
      deliveryNumber: 3,
      status: DeliveryStatus.completed,
      releaseSpeedKph: 125.0,
      releaseSpeedMph: 77.7,
      pitchX: -0.32, // Down leg
      pitchY: 3.2,   // Full
      lineClassification: 'down_leg',
      lengthClassification: 'full',
      swingDeviationDeg: -0.9,
      createdAt: DateTime.now().subtract(const Duration(minutes: 9)),
      feedback: const AiFeedback(
        deliveryId: 103,
        coachingTip: 'Drifted down leg side and overpitched. Front foot planted too closed during gather.',
        drillRecommendation: 'Align front foot pointing towards fine-off or middle stump at crease landing.',
        flawDetected: 'Closed front foot alignment',
        ruleFindings: ['full_overpitched', 'drifted_leg'],
      ),
    ),
    Delivery(
      id: 104,
      sessionId: 1,
      deliveryNumber: 4,
      status: DeliveryStatus.completed,
      releaseSpeedKph: 133.5,
      releaseSpeedMph: 83.0,
      pitchX: 0.22,
      pitchY: 7.4,  // Short
      lineClassification: 'outside_off',
      lengthClassification: 'short',
      swingDeviationDeg: 0.8,
      createdAt: DateTime.now().subtract(const Duration(minutes: 6)),
      feedback: const AiFeedback(
        deliveryId: 104,
        coachingTip: 'Aggressive short delivery released at peak speed. Good bounce above chest height.',
        drillRecommendation: 'Use sparingly as a surprise ball; aim for shoulder height.',
        ruleFindings: ['short_pitch', 'high_pace', 'steep_bounce'],
      ),
    ),
    Delivery(
      id: 105,
      sessionId: 1,
      deliveryNumber: 5,
      status: DeliveryStatus.completed,
      releaseSpeedKph: 129.0,
      releaseSpeedMph: 80.2,
      pitchX: 0.12,
      pitchY: 1.4,  // Yorker
      lineClassification: 'off_stump',
      lengthClassification: 'yorker',
      swingDeviationDeg: 1.2,
      createdAt: DateTime.now().subtract(const Duration(minutes: 3)),
      feedback: const AiFeedback(
        deliveryId: 105,
        coachingTip: 'Accurate toe-crusher yorker landing 1.4m from stumps right at base of off-stump.',
        drillRecommendation: 'Practice yorker target cone drill at death overs.',
        ruleFindings: ['yorker_length', 'base_of_stumps'],
      ),
    ),
  ];

  static List<BowlingSession> get initialSessions => [
    BowlingSession(
      id: 1,
      userId: 1,
      title: 'Target Length & Channel Practice',
      date: DateTime.now().subtract(const Duration(hours: 2)),
      pitchType: 'turf',
      totalDeliveries: 5,
      avgSpeedKph: 129.4,
      consistencyScore: 82.0,
      deliveries: List.from(sampleDeliveries),
    ),
    BowlingSession(
      id: 2,
      userId: 1,
      title: 'Outswing & Seam Corridor Drill',
      date: DateTime.now().subtract(const Duration(days: 2)),
      pitchType: 'synthetic',
      totalDeliveries: 12,
      avgSpeedKph: 127.1,
      consistencyScore: 78.5,
      deliveries: [],
    ),
    BowlingSession(
      id: 3,
      userId: 1,
      title: 'Death Overs Yorker Practice',
      date: DateTime.now().subtract(const Duration(days: 5)),
      pitchType: 'turf',
      totalDeliveries: 18,
      avgSpeedKph: 130.8,
      consistencyScore: 88.0,
      deliveries: [],
    ),
  ];
}
