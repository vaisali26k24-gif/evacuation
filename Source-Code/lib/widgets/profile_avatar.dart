import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class AvatarPreset {
  const AvatarPreset({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.label,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String label;
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    required this.avatarId,
    this.radius = 24,
  });

  final String name;
  final int avatarId;
  final double radius;

  static const presets = [
    AvatarPreset(
      icon: Icons.person_rounded,
      background: AppColors.softBlue,
      foreground: AppColors.modernBlue,
      label: 'Initials',
    ),
    AvatarPreset(
      icon: Icons.shield_outlined,
      background: AppColors.modernBlue,
      foreground: AppColors.pureWhite,
      label: 'Safety Lead',
    ),
    AvatarPreset(
      icon: Icons.local_fire_department_rounded,
      background: AppColors.softRed,
      foreground: AppColors.emergencyRed,
      label: 'Fire Warden',
    ),
    AvatarPreset(
      icon: Icons.health_and_safety_rounded,
      background: AppColors.deepBlue,
      foreground: AppColors.pureWhite,
      label: 'Responder',
    ),
    AvatarPreset(
      icon: Icons.engineering_rounded,
      background: Color(0xFFE2E8F0),
      foreground: AppColors.slateText,
      label: 'Facility Eng',
    ),
    AvatarPreset(
      icon: Icons.verified_user_rounded,
      background: AppColors.emergencyRed,
      foreground: AppColors.pureWhite,
      label: 'Inspector',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final safeIndex = avatarId.clamp(0, presets.length - 1);
    final preset = presets[safeIndex];
    final initials = _initials(name);

    return CircleAvatar(
      radius: radius,
      backgroundColor: preset.background,
      foregroundColor: preset.foreground,
      child: safeIndex == 0 && initials.isNotEmpty
          ? Text(
              initials,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: radius * 0.72,
              ),
            )
          : Icon(preset.icon, size: radius * 0.95),
    );
  }

  String _initials(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
