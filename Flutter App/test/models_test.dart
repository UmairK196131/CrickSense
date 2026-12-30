import 'package:cricksense/models/bowling_session.dart';
import 'package:cricksense/models/delivery.dart';
import 'package:cricksense/models/report_models.dart';
import 'package:cricksense/models/video_info.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

/// The fixtures are real responses captured from the FastAPI backend, so these
/// tests check that the Dart models match the API exactly.
void main() {
  test('session detail with deliveries and videos', () {
    final detail = SessionDetail.fromJson(sessionDetailJson);
    expect(detail.session.sessionName, isNotEmpty);
    expect(detail.deliveries, isNotEmpty);
    expect(detail.deliveries.first.line, isNotEmpty);
    expect(detail.videos.length, detail.session.videoCount);
  });

  test('delivery speed source', () {
    final d = Delivery.fromJson(calculatedDeliveryJson);
    expect(d.isSpeedCalculated, isTrue);
    expect(d.speed, closeTo(129.6, 0.001));
  });

  test('dashboard summary', () {
    final summary = DashboardSummary.fromJson(dashboardJson);
    expect(summary.stats.totalDeliveries, greaterThan(0));
    expect(summary.chart, isNotEmpty);
  });

  test('report overview and comparison', () {
    final overview = ReportOverview.fromJson(overviewJson);
    expect(overview.hasData, isTrue);
    expect(overview.lineDistribution.length, 6);
    final comparison = SessionComparison.fromJson(comparisonJson);
    expect(comparison.differences.containsKey('average_speed'), isTrue);
  });

  test('delivery input omits empty notes', () {
    final json = DeliveryInput(line: 'Off Stump', length: 'Good Length', notes: '   ').toJson();
    expect(json['notes'], isNull);
    expect(json.containsKey('delivery_number'), isFalse);
    expect(json.containsKey('speed_source'), isFalse);
  });

  test('video analysis result and ai_tracked speed source parse cleanly', () {
    final analysis = VideoAnalysisResult.fromJson({
      'video_id': 7,
      'ball_detected': true,
      'speed': 131.4,
      'distance': 16.4,
      'delivery_time': 0.45,
      'swing_angle': 1.9,
      'line': 'Outside Off',
      'length': 'Good Length',
      'pitch_location': 'Good Length / Outside Off (6.8 m)',
      'pitch_x': 0.41,
      'pitch_y': 0.34,
      'bounce_frame': 8,
      'ball_detected_frames': 12,
      'frames_processed': 15,
      'detection_method': 'motion_fallback',
      'impact_verdict': 'no_impact',
      'annotated_available': true,
      'annotated_url': '/videos/7/annotated',
      'message': 'Ball tracked across 12/15 frames.',
    });
    expect(analysis.ballDetected, isTrue);
    expect(analysis.speed, closeTo(131.4, 0.001));
    expect(analysis.annotatedAvailable, isTrue);

    final aiInput = DeliveryInput(
      speed: analysis.speed,
      speedSource: 'ai_tracked',
      line: analysis.line!,
      length: analysis.length!,
      videoId: analysis.videoId,
    ).toJson();
    expect(aiInput['speed_source'], 'ai_tracked');
  });
}
