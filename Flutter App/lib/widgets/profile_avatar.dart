import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/profile_service.dart';
import '../theme/app_colors.dart';

/// Profile picture loaded from the backend (with the auth header), or initials.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.name, required this.hasPhoto, this.size = 48});

  final String name;
  final bool hasPhoto;
  final double size;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.green, AppColors.greenDark])),
      child: Text(_initials, style: TextStyle(color: const Color(0xFF04150A), fontWeight: FontWeight.w900, fontSize: size * 0.38)),
    );
    if (!hasPhoto) return fallback;
    final service = context.read<ProfileService>();
    return ValueListenableBuilder<int>(
      valueListenable: ProfileService.photoVersion,
      builder: (context, version, _) => ClipOval(
        child: Image.network(
          service.photoUrl(version),
          headers: service.authHeaders,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      ),
    );
  }
}
