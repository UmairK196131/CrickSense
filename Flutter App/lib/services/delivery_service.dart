import '../core/api_client.dart';
import '../models/delivery.dart';

class DeliveryService {
  DeliveryService(this._api);

  final ApiClient _api;

  Future<Delivery> create(int sessionId, DeliveryInput input) async =>
      Delivery.fromJson(await _api.post('/sessions/$sessionId/deliveries', body: input.toJson()) as Map<String, dynamic>);

  Future<List<Delivery>> list(int sessionId) async =>
      (await _api.get('/sessions/$sessionId/deliveries') as List).map((e) => Delivery.fromJson(e as Map<String, dynamic>)).toList();

  Future<Delivery> get(int id) async => Delivery.fromJson(await _api.get('/deliveries/$id') as Map<String, dynamic>);

  Future<Delivery> update(int id, DeliveryInput input) async =>
      Delivery.fromJson(await _api.put('/deliveries/$id', body: input.toJson()) as Map<String, dynamic>);

  Future<void> delete(int id) => _api.delete('/deliveries/$id');
}
