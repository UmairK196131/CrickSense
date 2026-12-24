import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/cs_logo.dart';
import 'auth/login_screen.dart';
import 'home/home_shell.dart';

/// Shows the logo, then checks the saved token and opens Home or Login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const route = '/';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _error = null);
    final minimumSplash = Future<void>.delayed(const Duration(milliseconds: 1600));
    try {
      await context.read<AuthProvider>().restore();
      await minimumSplash;
      if (!mounted) return;
      final loggedIn = context.read<AuthProvider>().status == AuthStatus.authenticated;
      Navigator.pushReplacementNamed(context, loggedIn ? HomeShell.route : LoginScreen.route);
    } catch (e) {
      await minimumSplash;
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(colors: [Color(0xFF12301E), AppColors.background], radius: 0.9),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotationTransition(turns: _spin, child: const BallMark(size: 72)),
                  const SizedBox(height: 28),
                  const CsLogo(size: 40, showBall: false),
                  const SizedBox(height: 10),
                  const Text('Cricket Bowling Performance Analysis', style: TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 22),
                  const Text(
                    'Analyze Every Delivery. Improve Every Spell.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: 40),
                  if (_error == null)
                    const SizedBox(width: 160, child: LinearProgressIndicator(minHeight: 3, color: AppColors.green, backgroundColor: AppColors.border))
                  else ...[
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    const Text('Server: ${ApiConfig.baseUrl}', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    const SizedBox(height: 16),
                    FilledButton.icon(onPressed: _start, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
