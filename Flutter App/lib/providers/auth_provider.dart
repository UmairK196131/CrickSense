import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Holds the logged-in user and exposes login / register / logout.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

  AuthStatus status = AuthStatus.unknown;
  AppUser? user;
  bool busy = false;

  /// Called by the splash screen. Throws [ApiException] if the server cannot be reached.
  Future<void> restore() async {
    try {
      user = await _service.restore();
      status = user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _service.logout();
        user = null;
        status = AuthStatus.unauthenticated;
      } else {
        rethrow;
      }
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) => _run(() async {
        user = await _service.login(email, password);
        status = AuthStatus.authenticated;
      });

  Future<void> register({required String fullName, required String email, required String password, required String confirmPassword}) =>
      _run(() async {
        user = await _service.register(fullName: fullName, email: email, password: password, confirmPassword: confirmPassword);
        status = AuthStatus.authenticated;
      });

  Future<void> changePassword({required String current, required String newPassword, required String confirm}) =>
      _run(() => _service.changePassword(current: current, newPassword: newPassword, confirm: confirm));

  void updateName(String fullName) {
    if (user == null) return;
    user = AppUser(id: user!.id, fullName: fullName, email: user!.email, createdAt: user!.createdAt);
    notifyListeners();
  }

  Future<void> logout() async {
    await _service.logout();
    user = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// The server rejected the token (expired / invalid).
  Future<void> sessionExpired() async {
    if (status != AuthStatus.authenticated) return;
    await logout();
  }

  Future<void> _run(Future<void> Function() action) async {
    busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
