import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/profile.dart';
import '../../services/profile_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/profile_avatar.dart';
import '../settings/settings_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _reloadToken = 0;

  Future<void> _changePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(context, ImageSource.gallery)),
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Take a photo'), onTap: () => Navigator.pop(context, ImageSource.camera)),
        ]),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(source: source, maxWidth: 800, maxHeight: 800, imageQuality: 85);
    if (file == null || !mounted) return;
    try {
      await context.read<ProfileService>().uploadPhoto(file.path, file.name);
      if (!mounted) return;
      showMessage(context, 'Profile picture updated.');
      setState(() => _reloadToken++);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _edit(BowlerProfile profile) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => EditProfileScreen(profile: profile)));
    if (changed == true && mounted) setState(() => _reloadToken++);
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<ProfileService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bowler profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: AsyncView<BowlerProfile>(
        key: ValueKey(_reloadToken),
        load: service.getProfile,
        builder: (context, p, reload) => RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              child: Column(children: [
                Stack(children: [
                  ProfileAvatar(name: p.fullName, hasPhoto: p.hasProfilePicture, size: 104),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: AppColors.green,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Change photo',
                        iconSize: 18,
                        icon: const Icon(Icons.photo_camera, color: Color(0xFF04150A)),
                        onPressed: _changePhoto,
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Text(p.fullName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                Text(p.email),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                  if (p.bowlingStyle != null) Tag(p.bowlingStyle!),
                  if (p.bowlingArm != null) Tag(p.bowlingArm!, color: AppColors.blue),
                  if (p.age != null) Tag('${p.age} years', color: AppColors.amber),
                ]),
                if (!p.isComplete) ...[
                  const SizedBox(height: 12),
                  const Text('Add your age, bowling style and arm to complete your profile.', textAlign: TextAlign.center),
                ],
                const SizedBox(height: 14),
                OutlinedButton.icon(onPressed: () => _edit(p), icon: const Icon(Icons.edit_outlined), label: const Text('Edit profile')),
              ]),
            ),
            const SectionHeader('Career statistics'),
            StatGrid(children: [
              StatTile(label: 'Total sessions', value: '${p.stats.totalSessions}', icon: Icons.event_note),
              StatTile(label: 'Total deliveries', value: '${p.stats.totalDeliveries}', icon: Icons.sports_baseball_outlined),
              StatTile(label: 'Average speed', value: Fmt.speed(p.stats.averageSpeed), icon: Icons.speed),
              StatTile(label: 'Best speed', value: Fmt.speed(p.stats.bestSpeed), icon: Icons.emoji_events_outlined, valueColor: AppColors.amber),
              StatTile(label: 'Overall consistency', value: Fmt.consistency(p.stats.consistencyScore), icon: Icons.stacked_line_chart),
              StatTile(label: 'Accuracy', value: Fmt.percent(p.stats.accuracy), icon: Icons.gps_fixed),
            ]),
            const SectionHeader('Details'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(children: [
                InfoRow('Full name', p.fullName),
                InfoRow('Age', p.age?.toString() ?? 'Not set'),
                InfoRow('Bowling style', p.bowlingStyle ?? 'Not set'),
                InfoRow('Bowling arm', p.bowlingArm ?? 'Not set'),
                InfoRow('Height', p.height == null ? 'Not set' : '${p.height!.toStringAsFixed(0)} cm'),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
