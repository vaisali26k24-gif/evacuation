import 'package:material_ui/material_ui.dart';

import '../l10n/app_translations.dart';
import '../models/building_profile.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.preferences,
    required this.buildings,
    required this.onUpdateProfile,
    required this.onUpdatePreferences,
    required this.onManageBuildings,
    required this.onClearBuildings,
    required this.onLogout,
    required this.onDeleteAccount,
  });

  final UserAccount user;
  final UserPreferences preferences;
  final List<BuildingProfile> buildings;
  final Future<AuthResult> Function(UserAccount updated) onUpdateProfile;
  final ValueChanged<UserPreferences> onUpdatePreferences;
  final VoidCallback onManageBuildings;
  final Future<void> Function() onClearBuildings;
  final VoidCallback onLogout;
  final Future<void> Function() onDeleteAccount;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late UserAccount _user;
  late UserPreferences _preferences;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _preferences = widget.preferences;
  }

  void _savePreferences(UserPreferences preferences) {
    setState(() => _preferences = preferences);
    widget.onUpdatePreferences(preferences);
  }

  Future<void> _openEditProfile() async {
    final updatedUser = await showModalBottomSheet<UserAccount>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditProfileSheet(
        user: _user,
        onUpdateProfile: widget.onUpdateProfile,
      ),
    );
    if (updatedUser != null && mounted) {
      setState(() => _user = updatedUser);
    }
  }

  Future<void> _confirmClearBuildings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('Clear Saved Buildings?')),
        content: Text(dialogContext.tr(
          'This removes all saved building profiles from this device. You can add new buildings anytime.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emergencyRed,
              minimumSize: const Size(0, 40),
            ),
            child: Text(dialogContext.tr('Clear All')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.onClearBuildings();
    }
  }

  Future<void> _confirmDeleteProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('Delete Personal Profile?')),
        content: Text(dialogContext.tr(
          'This permanently removes your personal account from this device and signs you out.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emergencyRed,
              minimumSize: const Size(0, 40),
            ),
            child: Text(dialogContext.tr('Delete Profile')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (!mounted) return;
      Navigator.of(context).pop();
      await widget.onDeleteAccount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final prefs = _preferences;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(context.tr('Profile & Settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ProfileAvatar(
                    name: user.name,
                    avatarId: user.avatarId,
                    radius: 40,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.slateText,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: const TextStyle(color: AppColors.mutedText),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      user.role,
                      style: const TextStyle(
                        color: AppColors.modernBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _openEditProfile,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit Profile & Picture'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('Saved Building Information'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.slateText,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.apartment_rounded, color: AppColors.modernBlue),
                  title: Text(context.tr('Manage Saved Buildings')),
                  subtitle: Text('${widget.buildings.length} building profiles stored'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onManageBuildings();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined, color: AppColors.emergencyRed),
                  title: Text(
                    context.tr('Delete All Saved Buildings'),
                    style: TextStyle(color: AppColors.emergencyRed, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Remove all building layouts from this device'),
                  onTap: widget.buildings.isEmpty ? null : _confirmClearBuildings,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('Preferences'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.slateText,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.language_rounded,
                    color: AppColors.modernBlue,
                  ),
                  title: Text(context.tr('Language')),
                  subtitle: Text(context.tr(
                    'Choose the language used throughout the app',
                  )),
                  trailing: DropdownButton<String>(
                    value: prefs.languageCode,
                    items: [
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(context.tr('English')),
                      ),
                      DropdownMenuItem(
                        value: 'ta',
                        child: Text(context.tr('Tamil')),
                      ),
                    ],
                    onChanged: (languageCode) {
                      if (languageCode == null) return;
                      _savePreferences(
                        prefs.copyWith(languageCode: languageCode),
                      );
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode_outlined,
                    color: AppColors.modernBlue,
                  ),
                  title: Text(
                    context.tr(prefs.darkMode ? 'Dark mode' : 'Light mode'),
                  ),
                  subtitle: Text(context.tr(
                    'Use a dark color scheme throughout the app',
                  )),
                  value: prefs.darkMode,
                  onChanged: (value) {
                    _savePreferences(prefs.copyWith(darkMode: value));
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined, color: AppColors.modernBlue),
                  title: Text(context.tr('Emergency Drill Reminders')),
                  subtitle: Text(context.tr('Quarterly inspection & drill prompts')),
                  value: prefs.drillReminders,
                  onChanged: (value) {
                    final next = prefs.copyWith(drillReminders: value);
                    _savePreferences(next);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.contrast_rounded, color: AppColors.modernBlue),
                  title: Text(context.tr('High-Contrast Exit Map')),
                  subtitle: Text(context.tr('Emphasize primary exit routes in red/blue')),
                  value: prefs.highContrastMap,
                  onChanged: (value) {
                    final next = prefs.copyWith(highContrastMap: value);
                    _savePreferences(next);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.verified_outlined, color: AppColors.modernBlue),
                  title: Text(context.tr('Auto-Verify Exit Signage')),
                  subtitle: Text(context.tr('Highlight missing signage during audits')),
                  value: prefs.autoVerifyExits,
                  onChanged: (value) {
                    final next = prefs.copyWith(autoVerifyExits: value);
                    _savePreferences(next);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('Account Management'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.slateText,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.slateText),
                  title: Text(context.tr('Sign Out')),
                  subtitle: Text(context.tr('Return to the login screen')),
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onLogout();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.person_remove_outlined, color: AppColors.emergencyRed),
                  title: Text(
                    context.tr('Delete Personal Profile'),
                    style: TextStyle(color: AppColors.emergencyRed, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Permanently remove your profile from this device'),
                  onTap: _confirmDeleteProfile,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.user,
    required this.onUpdateProfile,
  });

  final UserAccount user;
  final Future<AuthResult> Function(UserAccount updated) onUpdateProfile;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _roleController;
  late int _selectedAvatar;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
    _roleController = TextEditingController(text: widget.user.role);
    _selectedAvatar = widget.user.avatarId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final updated = widget.user.copyWith(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      role: _roleController.text.trim(),
      avatarId: _selectedAvatar,
    );
    final result = await widget.onUpdateProfile(updated);
    if (!mounted) return;
    if (result.success && result.user != null) {
      Navigator.of(context).pop(result.user);
    } else {
      setState(() => _error = result.error ?? 'Update failed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('Edit Personal Profile'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('Profile Picture'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(ProfileAvatar.presets.length, (index) {
                  final selected = index == _selectedAvatar;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedAvatar = index),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? AppColors.modernBlue : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: ProfileAvatar(
                        name: _nameController.text,
                        avatarId: index,
                        radius: 22,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.softRed,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.emergencyRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: context.tr('Full Name'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? context.tr('Enter your name')
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: context.tr('Email Address'),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  return (!text.contains('@') || !text.contains('.'))
                      ? context.tr('Enter a valid email')
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roleController,
                decoration: InputDecoration(
                  labelText: context.tr('Safety Role'),
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(context.tr('Save Profile')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
