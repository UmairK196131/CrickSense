import 'package:cricksense/models/user.dart';
import 'package:cricksense/providers/auth_provider.dart';
import 'package:cricksense/screens/auth/login_screen.dart';
import 'package:cricksense/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Stand-in for the real service so the widget test needs no server.
class FakeAuthService implements AuthService {
  String? lastEmail;

  @override
  Future<AppUser> login(String email, String password) async {
    lastEmail = email;
    if (password != 'Bowler2026') throw Exception('Incorrect email or password.');
    return AppUser(id: 1, fullName: 'Ali Raza', email: email);
  }

  @override
  Future<AppUser> register({required String fullName, required String email, required String password, required String confirmPassword}) async =>
      AppUser(id: 1, fullName: fullName, email: email);

  @override
  Future<AppUser?> restore() async => null;

  @override
  Future<void> changePassword({required String current, required String newPassword, required String confirm}) async {}

  @override
  Future<void> logout() async {}
}

Widget _app(FakeAuthService service) => ChangeNotifierProvider(
      create: (_) => AuthProvider(service),
      child: const MaterialApp(home: LoginScreen()),
    );

void main() {
  testWidgets('shows validation errors for empty fields', (tester) async {
    final service = FakeAuthService();
    await tester.pumpWidget(_app(service));
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pump();
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    expect(service.lastEmail, isNull); // no request was made
  });

  testWidgets('shows the server error message on a wrong password', (tester) async {
    final service = FakeAuthService();
    await tester.pumpWidget(_app(service));
    await tester.enterText(find.byKey(const Key('login_email')), 'ali@uni.edu');
    await tester.enterText(find.descendant(of: find.byKey(const Key('login_password')), matching: find.byType(TextFormField)), 'WrongPass1');
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pumpAndSettle();
    expect(service.lastEmail, 'ali@uni.edu');
    expect(find.textContaining('Incorrect email or password'), findsOneWidget);
  });
}
