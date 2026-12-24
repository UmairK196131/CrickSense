import '../core/api_client.dart';
import '../models/user.dart';

/// Authentication calls. On success the token is saved in secure storage.
class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<AppUser> login(String email, String password) async {
    final data = await _api.post('/auth/login', body: {'email': email.trim(), 'password': password});
    await _api.setToken(data['access_token'] as String);
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<AppUser> register({required String fullName, required String email, required String password, required String confirmPassword}) async {
    final data = await _api.post('/auth/register', body: {
      'full_name': fullName.trim(),
      'email': email.trim(),
      'password': password,
      'confirm_password': confirmPassword,
    });
    await _api.setToken(data['access_token'] as String);
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  /// Returns the user for a saved token, or null when no token is saved.
  Future<AppUser?> restore() async {
    final token = await _api.loadToken();
    if (token == null) return null;
    final data = await _api.get('/auth/me');
    return AppUser.fromJson(data as Map<String, dynamic>);
  }

  Future<void> changePassword({required String current, required String newPassword, required String confirm}) =>
      _api.post('/auth/change-password', body: {
        'current_password': current,
        'new_password': newPassword,
        'confirm_new_password': confirm,
      });

  Future<void> logout() => _api.setToken(null);
}
