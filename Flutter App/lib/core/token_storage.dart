import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the JWT access token in encrypted storage (Android Keystore).
/// The password itself is never stored on the phone.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'cricksense_access_token';
  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);
  Future<void> save(String token) => _storage.write(key: _key, value: token);
  Future<void> clear() => _storage.delete(key: _key);
}
