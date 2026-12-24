import 'package:flutter/material.dart';

import '../dashboard/dashboard_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';
import '../sessions/session_history_screen.dart';

/// Main screen with the bottom navigation bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static const route = '/home';

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // Changing the key rebuilds a tab, so it reloads fresh data when opened.
  final _keys = List.generate(4, (_) => UniqueKey());

  void _open(int index) {
    setState(() {
      _index = index;
      _keys[index] = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(key: _keys[0], onOpenTab: _open),
      SessionHistoryScreen(key: _keys[1]),
      ReportsScreen(key: _keys[2]),
      ProfileScreen(key: _keys[3]),
    ];
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _open,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'Sessions'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
