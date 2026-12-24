import 'dart:typed_data';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../models/bowling_session.dart';

class SessionService {
  SessionService(this._api);

  final ApiClient _api;

  Future<BowlingSession> create({
    required String name,
    String? bowlingStyle,
    String? bowlingArm,
    String? location,
    String? notes,
  }) async {
    final data = await _api.post('/sessions', body: {
      'session_name': name.trim(),
      'bowling_style': bowlingStyle,
      'bowling_arm': bowlingArm,
      'location': _blankToNull(location),
      'notes': _blankToNull(notes),
    });
    return BowlingSession.fromJson(data as Map<String, dynamic>);
  }

  Future<List<BowlingSession>> list({String? search, DateTime? from, DateTime? to, String? status}) async {
    final data = await _api.get('/sessions', query: {
      'search': search?.trim(),
      'date_from': from == null ? null : Fmt.apiDate(from),
      'date_to': to == null ? null : Fmt.apiDate(to),
      'status': status,
    });
    return (data as List).map((e) => BowlingSession.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<SessionDetail> get(int id) async => SessionDetail.fromJson(await _api.get('/sessions/$id') as Map<String, dynamic>);

  Future<BowlingSession> update(int id, {required String name, String? location, String? notes}) async {
    final data = await _api.put('/sessions/$id', body: {
      'session_name': name.trim(),
      'location': _blankToNull(location),
      'notes': _blankToNull(notes),
    });
    return BowlingSession.fromJson(data as Map<String, dynamic>);
  }

  Future<BowlingSession> finish(int id) async =>
      BowlingSession.fromJson(await _api.post('/sessions/$id/finish') as Map<String, dynamic>);

  Future<void> delete(int id) => _api.delete('/sessions/$id');

  Future<Uint8List> pdf(int id) => _api.getBytes('/reports/pdf', query: {'session_id': id});

  static String? _blankToNull(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
}
