import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/app_localizations.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _skipLoginMode = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _skipLoginMode = prefs.getBool('skipLoginMode') ?? false;
    });
  }

  Future<void> _toggleSkipLoginMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('skipLoginMode', value);
    setState(() {
      _skipLoginMode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.navSettings ?? 'Settings'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        children: [
          // Profile Section
          _buildSectionHeader(l10n?.editProfile ?? 'Profile'),
          _buildSettingsTile(
            icon: Icons.person_outline,
            title: l10n?.editProfile ?? 'Edit Profile',
            onTap: () {
              Navigator.pushNamed(context, '/edit-profile');
            },
          ),
          _buildSettingsTile(
            icon: Icons.lock_outline,
            title: l10n?.password ?? 'Change Password',
            onTap: () {
              Navigator.pushNamed(context, '/change-password');
            },
          ),

          const Divider(height: 32),

          // App Settings Section
          _buildSectionHeader(l10n?.appName ?? 'App Settings'),
          _buildSettingsTile(
            icon: Icons.notifications_outlined,
            title: l10n?.notifications ?? 'Notifications',
            onTap: () {
              Navigator.pushNamed(context, '/notifications');
            },
          ),
          _buildSettingsTile(
            icon: Icons.language,
            title: l10n?.language ?? 'Language',
            subtitle: 'English',
            onTap: () {
              // Show language picker
            },
          ),
          _buildSettingsTile(
            icon: Icons.dark_mode_outlined,
            title: l10n?.darkMode ?? 'Dark Mode',
            trailing: Switch(
              value: false,
              onChanged: (value) {
                // Toggle dark mode
              },
              activeThumbColor: AppColors.primaryColor,
            ),
            onTap: () {
              // Toggle dark mode
            },
          ),
          _buildSettingsTile(
            icon: Icons.login_outlined,
            title: 'Skip Login',
            subtitle: 'Skip login screen and go directly to home',
            trailing: Switch(
              value: _skipLoginMode,
              onChanged: _toggleSkipLoginMode,
              activeThumbColor: AppColors.primaryColor,
            ),
            onTap: () {
              _toggleSkipLoginMode(!_skipLoginMode);
            },
          ),

          const Divider(height: 32),

          // Data & Storage Section
          _buildSectionHeader(l10n?.myUploads ?? 'Data & Storage'),
          _buildSettingsTile(
            icon: Icons.cloud_upload_outlined,
            title: l10n?.myUploads ?? 'Sync Data',
            onTap: () {
              // Trigger data sync
            },
          ),
          _buildSettingsTile(
            icon: Icons.storage_outlined,
            title: l10n?.clearCache ?? 'Storage',
            subtitle: '125 MB used',
            onTap: () {
              // Navigate to storage management
            },
          ),

          const Divider(height: 32),

          // Support Section
          _buildSectionHeader(l10n?.contactSupport ?? 'Support'),
          _buildSettingsTile(
            icon: Icons.help_outline,
            title: l10n?.tryAgain ?? 'Help & FAQ',
            onTap: () {
              // Navigate to help
            },
          ),
          _buildSettingsTile(
            icon: Icons.info_outline,
            title: l10n?.about ?? 'About',
            subtitle: '${l10n?.version ?? 'Version'} 1.0.0',
            onTap: () {
              // Show about dialog
            },
          ),

          const Divider(height: 32),

          // Logout
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: () {
                _showLogoutDialog(context, l10n);
              },
              icon: const Icon(Icons.logout),
              label: Text(l10n?.logout ?? 'Logout'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryColor,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: trailing ?? const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _showLogoutDialog(BuildContext context, AppLocalizations? l10n) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n?.logout ?? 'Logout'),
        content: Text(
          l10n?.confirmSubmit ?? 'Are you sure you want to logout?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n?.cancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              // Keep skip login mode setting after logout
              await prefs.setBool('skipLoginMode', _skipLoginMode);

              if (context.mounted) {
                Navigator.pop(context);
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
            child: Text(
              l10n?.logout ?? 'Logout',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
