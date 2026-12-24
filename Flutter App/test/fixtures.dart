// Real responses captured from the CrickSense FastAPI backend (see tests in cricksense_backend).
// ignore_for_file: prefer_single_quotes
import 'dart:convert';

final Map<String, dynamic> sessionDetailJson = jsonDecode(r'''{
 "id": 1,
 "user_id": 1,
 "session_name": "Morning nets",
 "bowling_style": "Fast",
 "bowling_arm": "Right Arm",
 "location": "University ground",
 "notes": null,
 "start_time": "2026-12-12T12:45:56.000032Z",
 "end_time": "2026-12-12T12:45:56.060345Z",
 "status": "completed",
 "duration_seconds": 0,
 "total_deliveries": 3,
 "average_speed": 124.53,
 "best_speed": 129.6,
 "accuracy": 100.0,
 "consistency_score": 96.84,
 "average_quality_score": 83.33,
 "average_threat_score": 80.4,
 "video_count": 1,
 "deliveries": [
  {
   "id": 1,
   "session_id": 1,
   "delivery_number": 1,
   "speed": 129.6,
   "speed_source": "calculated",
   "distance": 18.0,
   "delivery_time": 0.5,
   "swing_angle": 1.5,
   "line": "Off Stump",
   "length": "Good Length",
   "pitch_location": "Good Length / Off Stump (7.0 m)",
   "pitch_x": 0.45,
   "pitch_y": 0.35,
   "is_accurate": true,
   "hit_target": true,
   "batsman_beaten": true,
   "outcome": "Wicket",
   "delivery_quality_score": 100.0,
   "wicket_threat_score": 100.0,
   "notes": "Nice",
   "video_id": null,
   "created_at": "2026-12-12T12:45:56.016442"
  },
  {
   "id": 2,
   "session_id": 1,
   "delivery_number": 2,
   "speed": 120.0,
   "speed_source": "manual",
   "distance": null,
   "delivery_time": null,
   "swing_angle": null,
   "line": "Off Stump",
   "length": "Good Length",
   "pitch_location": null,
   "pitch_x": null,
   "pitch_y": null,
   "is_accurate": true,
   "hit_target": false,
   "batsman_beaten": false,
   "outcome": null,
   "delivery_quality_score": 75.0,
   "wicket_threat_score": 70.6,
   "notes": null,
   "video_id": null,
   "created_at": "2026-12-12T12:45:56.028185"
  },
  {
   "id": 3,
   "session_id": 1,
   "delivery_number": 3,
   "speed": 124.0,
   "speed_source": "manual",
   "distance": null,
   "delivery_time": null,
   "swing_angle": null,
   "line": "Off Stump",
   "length": "Good Length",
   "pitch_location": null,
   "pitch_x": null,
   "pitch_y": null,
   "is_accurate": true,
   "hit_target": false,
   "batsman_beaten": false,
   "outcome": null,
   "delivery_quality_score": 75.0,
   "wicket_threat_score": 70.6,
   "notes": null,
   "video_id": null,
   "created_at": "2026-12-12T12:45:56.036381"
  }
 ],
 "videos": [
  {
   "id": 1,
   "session_id": 1,
   "file_name": "0fbc5c19613d4b7aa5195e331c7e65ae.mp4",
   "original_name": "ball.mp4",
   "file_size": 100,
   "content_type": "video/mp4",
   "created_at": "2026-12-12T12:45:56.052916Z",
   "download_url": "/videos/1/file"
  }
 ]
}''') as Map<String, dynamic>;

final Map<String, dynamic> calculatedDeliveryJson = jsonDecode(r'''{
 "id": 1,
 "session_id": 1,
 "delivery_number": 1,
 "speed": 129.6,
 "speed_source": "calculated",
 "distance": 18.0,
 "delivery_time": 0.5,
 "swing_angle": 1.5,
 "line": "Off Stump",
 "length": "Good Length",
 "pitch_location": "Good Length / Off Stump (7.0 m)",
 "pitch_x": 0.45,
 "pitch_y": 0.35,
 "is_accurate": true,
 "hit_target": true,
 "batsman_beaten": true,
 "outcome": "Wicket",
 "delivery_quality_score": 100.0,
 "wicket_threat_score": 100.0,
 "notes": "Nice",
 "video_id": null,
 "created_at": "2026-12-12T12:45:56.016442"
}''') as Map<String, dynamic>;

final Map<String, dynamic> dashboardJson = jsonDecode(r'''{
 "user": {
  "id": 1,
  "full_name": "Ali Raza",
  "email": "ali@example.com"
 },
 "profile": {
  "age": 21,
  "bowling_style": "Fast",
  "bowling_arm": "Right Arm",
  "has_profile_picture": false
 },
 "stats": {
  "total_sessions": 2,
  "total_deliveries": 4,
  "average_speed": 125.9,
  "best_speed": 130.0,
  "accuracy": 100.0,
  "consistency_score": 96.7,
  "average_quality_score": 79.38,
  "average_threat_score": 76.17
 },
 "recent_sessions": [
  {
   "id": 2,
   "user_id": 1,
   "session_name": "Evening",
   "bowling_style": "Fast",
   "bowling_arm": "Right Arm",
   "location": "University ground",
   "notes": null,
   "start_time": "2026-12-12T12:45:56.069211+00:00",
   "end_time": null,
   "status": "active",
   "duration_seconds": 0,
   "total_deliveries": 1,
   "average_speed": 130.0,
   "best_speed": 130.0,
   "accuracy": 100.0,
   "consistency_score": null,
   "average_quality_score": 67.5,
   "average_threat_score": 63.5,
   "video_count": 0
  },
  {
   "id": 1,
   "user_id": 1,
   "session_name": "Morning nets",
   "bowling_style": "Fast",
   "bowling_arm": "Right Arm",
   "location": "University ground",
   "notes": null,
   "start_time": "2026-12-12T12:45:56.000032+00:00",
   "end_time": "2026-12-12T12:45:56.060345+00:00",
   "status": "completed",
   "duration_seconds": 0,
   "total_deliveries": 3,
   "average_speed": 124.53,
   "best_speed": 129.6,
   "accuracy": 100.0,
   "consistency_score": 96.84,
   "average_quality_score": 83.33,
   "average_threat_score": 80.4,
   "video_count": 1
  }
 ],
 "active_session": {
  "id": 2,
  "user_id": 1,
  "session_name": "Evening",
  "bowling_style": "Fast",
  "bowling_arm": "Right Arm",
  "location": "University ground",
  "notes": null,
  "start_time": "2026-12-12T12:45:56.069211+00:00",
  "end_time": null,
  "status": "active",
  "duration_seconds": 0,
  "total_deliveries": 1,
  "average_speed": 130.0,
  "best_speed": 130.0,
  "accuracy": 100.0,
  "consistency_score": null,
  "average_quality_score": 67.5,
  "average_threat_score": 63.5,
  "video_count": 0
 },
 "performance_chart": [
  {
   "id": 1,
   "session_name": "Morning nets",
   "start_time": "2026-12-12T12:45:56.000032+00:00",
   "status": "completed",
   "total_deliveries": 3,
   "average_speed": 124.53,
   "best_speed": 129.6,
   "accuracy": 100.0,
   "consistency_score": 96.84,
   "average_quality_score": 83.33,
   "average_threat_score": 80.4
  },
  {
   "id": 2,
   "session_name": "Evening",
   "start_time": "2026-12-12T12:45:56.069211+00:00",
   "status": "active",
   "total_deliveries": 1,
   "average_speed": 130.0,
   "best_speed": 130.0,
   "accuracy": 100.0,
   "consistency_score": null,
   "average_quality_score": 67.5,
   "average_threat_score": 63.5
  }
 ],
 "min_speeds_for_consistency": 3
}''') as Map<String, dynamic>;

final Map<String, dynamic> overviewJson = jsonDecode(r'''{
 "date_from": null,
 "date_to": null,
 "has_data": true,
 "overall": {
  "total_deliveries": 4,
  "speed_records": 4,
  "average_speed": 125.9,
  "best_speed": 130.0,
  "accuracy": 100.0,
  "consistency_score": 96.7,
  "average_quality_score": 79.38,
  "average_threat_score": 76.17,
  "batsman_beaten_count": 1,
  "target_hit_count": 1,
  "total_sessions": 2
 },
 "sessions": [
  {
   "id": 1,
   "session_name": "Morning nets",
   "start_time": "2026-12-12T12:45:56.000032+00:00",
   "status": "completed",
   "total_deliveries": 3,
   "average_speed": 124.53,
   "best_speed": 129.6,
   "accuracy": 100.0,
   "consistency_score": 96.84,
   "average_quality_score": 83.33,
   "average_threat_score": 80.4
  },
  {
   "id": 2,
   "session_name": "Evening",
   "start_time": "2026-12-12T12:45:56.069211+00:00",
   "status": "active",
   "total_deliveries": 1,
   "average_speed": 130.0,
   "best_speed": 130.0,
   "accuracy": 100.0,
   "consistency_score": null,
   "average_quality_score": 67.5,
   "average_threat_score": 63.5
  }
 ],
 "line_distribution": {
  "Wide Outside Off": 0,
  "Outside Off": 1,
  "Off Stump": 3,
  "Middle Stump": 0,
  "Leg Stump": 0,
  "Outside Leg": 0
 },
 "length_distribution": {
  "Yorker": 0,
  "Full Length": 0,
  "Good Length": 4,
  "Short of Good Length": 0,
  "Short Ball": 0,
  "Bouncer": 0
 },
 "outcome_distribution": {
  "Dot Ball": 0,
  "Runs Scored": 0,
  "Boundary": 0,
  "Wicket": 1,
  "Wide": 0,
  "No Ball": 0
 },
 "best": {
  "best_quality": {
   "id": 1,
   "session_id": 1,
   "session_name": "Morning nets",
   "session_date": "2026-12-12T12:45:56.000032+00:00",
   "delivery_number": 1,
   "speed": 129.6,
   "speed_source": "calculated",
   "line": "Off Stump",
   "length": "Good Length",
   "outcome": "Wicket",
   "delivery_quality_score": 100.0,
   "wicket_threat_score": 100.0
  },
  "fastest": {
   "id": 4,
   "session_id": 2,
   "session_name": "Evening",
   "session_date": "2026-12-12T12:45:56.069211+00:00",
   "delivery_number": 1,
   "speed": 130.0,
   "speed_source": "manual",
   "line": "Outside Off",
   "length": "Good Length",
   "outcome": null,
   "delivery_quality_score": 67.5,
   "wicket_threat_score": 63.5
  },
  "highest_threat": {
   "id": 1,
   "session_id": 1,
   "session_name": "Morning nets",
   "session_date": "2026-12-12T12:45:56.000032+00:00",
   "delivery_number": 1,
   "speed": 129.6,
   "speed_source": "calculated",
   "line": "Off Stump",
   "length": "Good Length",
   "outcome": "Wicket",
   "delivery_quality_score": 100.0,
   "wicket_threat_score": 100.0
  }
 }
}''') as Map<String, dynamic>;

final Map<String, dynamic> comparisonJson = jsonDecode(r'''{
 "session_a": {
  "id": 1,
  "session_name": "Morning nets",
  "start_time": "2026-12-12T12:45:56.000032+00:00",
  "status": "completed",
  "total_deliveries": 3,
  "average_speed": 124.53,
  "best_speed": 129.6,
  "accuracy": 100.0,
  "consistency_score": 96.84,
  "average_quality_score": 83.33,
  "average_threat_score": 80.4
 },
 "session_b": {
  "id": 2,
  "session_name": "Evening",
  "start_time": "2026-12-12T12:45:56.069211+00:00",
  "status": "active",
  "total_deliveries": 1,
  "average_speed": 130.0,
  "best_speed": 130.0,
  "accuracy": 100.0,
  "consistency_score": null,
  "average_quality_score": 67.5,
  "average_threat_score": 63.5
 },
 "differences": {
  "total_deliveries": -2,
  "average_speed": 5.47,
  "best_speed": 0.4,
  "accuracy": 0.0,
  "consistency_score": null,
  "average_quality_score": -15.83,
  "average_threat_score": -16.9
 }
}''') as Map<String, dynamic>;
