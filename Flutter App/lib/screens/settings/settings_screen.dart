import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../models/profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/profile_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/cs_logo.dart';
import '../profile/edit_profile_screen.dart';
import '../reports/scoring_rules_screen.dart';
import 'change_password_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  PermissionStatus? _camera;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Re-check after the user returns from the system settings app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkCamera();
  }

  Future<void> _checkCamera() async {
    final status = await Permission.camera.status;
    if (mounted) setState(() => _camera = status);
  }

  Future<void> _requestCamera() async {
    final status = await Permission.camera.request();
    if (!mounted) return;
    setState(() => _camera = status);
    if (status.isPermanentlyDenied) await openAppSettings();
  }

  Future<void> _editProfile() async {
    try {
      final BowlerProfile profile = await context.read<ProfileService>().getProfile();
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen(profile: profile)));
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _logout() async {
    final ok = await confirmDialog(context, title: 'Log out?', message: 'Your data stays saved on the server. You can log in again at any time.', confirm: 'Log out');
    if (ok && mounted) await context.read<AuthProvider>().logout();
  }

  String get _cameraLabel => switch (_camera) {
        PermissionStatus.granted => 'Allowed',
        PermissionStatus.denied => 'Not allowed yet',
        PermissionStatus.permanentlyDenied => 'Blocked - open settings to allow',
        PermissionStatus.restricted => 'Restricted on this device',
        PermissionStatus.limited => 'Limited',
        _ => 'Checking…',
      };

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const _Header('Account'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Update profile'),
              subtitle: Text(user?.email ?? ''),
              trailing: const Icon(Icons.chevron_right),
              onTap: _editProfile,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Change password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
            ),
          ]),
        ),
        const _Header('Notification preferences'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(children: [
            for (final entry in SettingsProvider.keys.entries)
              SwitchListTile(
                title: Text(entry.value.$1, style: const TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(entry.value.$2),
                value: settings.value(entry.key),
                onChanged: (v) => settings.set(entry.key, v),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text('Saved on this phone. These are in-app messages; CrickSense does not send push notifications.', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ),
          ]),
        ),
        const _Header('Camera'),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.videocam_outlined, color: AppColors.green),
              const SizedBox(width: 10),
              const Expanded(child: Text('Camera permission', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600))),
              Tag(_cameraLabel, color: _camera == PermissionStatus.granted ? AppColors.green : AppColors.amber),
            ]),
            const SizedBox(height: 10),
            const Text(
              'The camera is used only to record bowling videos during a session. Videos are saved on your phone and uploaded to your CrickSense server only when you choose "Upload". '
              'CrickSense does not detect or track the ball automatically. Microphone access is not needed.',
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 10, children: [
              if (_camera != PermissionStatus.granted) OutlinedButton(onPressed: _requestCamera, child: const Text('Allow camera')),
              const TextButton(onPressed: openAppSettings, child: Text('Open app settings')),
            ]),
          ]),
        ),
        const _Header('About'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Application information'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'CrickSense',
                applicationVersion: '1.0.0',
                applicationIcon: const BallMark(size: 40),
                applicationLegalese: 'Final Year Project - Cricket Bowling Performance Analysis System.',
                children: const [
                  SizedBox(height: 12),
                  Text('Record bowling sessions and videos, enter delivery measurements, and review statistics calculated with transparent rules. '
                      'No AI or machine learning is used. "View licenses" lists every open-source package and its licence.'),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.calculate_outlined),
              title: const Text('How scores are calculated'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScoringRulesScreen())),
            ),
            const Divider(height: 1),
            const ListTile(leading: Icon(Icons.dns_outlined), title: Text('Server address'), subtitle: Text(ApiConfig.baseUrl)),
          ]),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, side: BorderSide(color: AppColors.red.withValues(alpha: 0.5))),
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: AppColors.green)),
      );
}
