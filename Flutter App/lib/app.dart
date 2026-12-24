import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home/home_shell.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

final navigatorKey = GlobalKey<NavigatorState>();

class CrickSenseApp extends StatefulWidget {
  const CrickSenseApp({super.key});

  @override
  State<CrickSenseApp> createState() => _CrickSenseAppState();
}

class _CrickSenseAppState extends State<CrickSenseApp> {
  late final AuthProvider _auth;
  AuthStatus _lastStatus = AuthStatus.unknown;

  @override
  void initState() {
    super.initState();
    // When the user logs out (or the token expires) anywhere, go back to Login.
    _auth = context.read<AuthProvider>();
    _auth.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    final status = _auth.status;
    if (_lastStatus == AuthStatus.authenticated && status == AuthStatus.unauthenticated) {
      navigatorKey.currentState?.pushNamedAndRemoveUntil(LoginScreen.route, (_) => false);
    }
    _lastStatus = status;
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CrickSense',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      initialRoute: SplashScreen.route,
      routes: {
        SplashScreen.route: (_) => const SplashScreen(),
        LoginScreen.route: (_) => const LoginScreen(),
        RegisterScreen.route: (_) => const RegisterScreen(),
        HomeShell.route: (_) => const HomeShell(),
      },
    );
  }
}
