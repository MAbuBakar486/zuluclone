import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app_constants.dart';
import '../../../services/mock_data_service.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/theme_viewmodel.dart';
import '../../../widgets/contact_avatar.dart';
import '../../../services/localization_service.dart';

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeNotifier = ref.read(themeProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final localization = ref.watch(localizationProvider);
    final self = MockDataService.currentUser;

    return ListView(
      children: [
        // Profile Card
        InkWell(
          onTap: () => context.push('/profile-detail'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
            child: Row(
              children: [
                ContactAvatar(user: self, radius: 32, heroTag: 'profile_avatar'),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        self.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? zuluappWhite : zuluappBlack,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        self.about,
                        style: TextStyle(
                          fontSize: 14,
                          color: zuluappGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.qr_code, color: zuluappPRIMARYcolor),
              ],
            ),
          ),
        ),
        Divider(color: isDark ? Colors.white10 : Colors.black12, height: 1),

        // Settings items
        _buildSettingsTile(
          icon: Icons.key,
          title: 'Account',
          subtitle: 'Security notifications, change number',
          isDark: isDark,
          onTap: () {},
        ),
        _buildSettingsTile(
          icon: Icons.lock,
          title: 'Privacy',
          subtitle: 'Block contacts, disappearing messages',
          isDark: isDark,
          onTap: () {},
        ),
        _buildSettingsTile(
          icon: Icons.palette,
          title: 'Theme & Wallpapers',
          subtitle: 'Theme: ${themeMode.name.toUpperCase()}, solid color walls',
          isDark: isDark,
          onTap: () => _showThemeDialog(context, themeNotifier, themeMode, isDark),
        ),
        _buildSettingsTile(
          icon: Icons.notifications,
          title: 'Notifications',
          subtitle: 'Message, group & call tones',
          isDark: isDark,
          onTap: () {},
        ),

        // Storage Breakdown Chart Section
        _buildStorageSection(isDark),

        _buildSettingsTile(
          icon: Icons.help_outline,
          title: 'Help',
          subtitle: 'Help center, contact us, privacy policy',
          isDark: isDark,
          onTap: () {},
        ),
        _buildSettingsTile(
          icon: Icons.people_outline,
          title: localization.translate('share'),
          subtitle: 'Share App with friends',
          isDark: isDark,
          onTap: () {},
        ),
        _buildSettingsTile(
          icon: Icons.logout,
          title: localization.translate('logout'),
          subtitle: 'Log out from ZuluApp',
          isDark: isDark,
          textColor: zuluappREDbuttonColor,
          onTap: () => _showLogoutDialog(context, ref),
        ),
        const SizedBox(height: 20),
        Center(
          child: Column(
            children: [
              Icon(Icons.lock, size: 14, color: zuluappGrey),
              const SizedBox(height: 4),
              Text(
                localization.translate('encryptionshort'),
                style: TextStyle(color: zuluappGrey, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: textColor ?? zuluappGrey, size: 24),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: textColor ?? (isDark ? zuluappWhite : zuluappBlack),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: zuluappGrey, fontSize: 13),
      ),
      trailing: const Icon(Icons.chevron_right, size: 20),
    );
  }

  Widget _buildStorageSection(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.pie_chart_outline, color: zuluappPRIMARYcolor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Storage Breakdown',
                      style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? zuluappWhite : zuluappBlack),
                    ),
                  ],
                ),
                Text(
                  '1.2 GB of 64 GB used',
                  style: TextStyle(fontSize: 12, color: zuluappGrey),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Multi-colored storage bar chart
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    Expanded(flex: 30, child: Container(color: zuluappPRIMARYcolor)),
                    Expanded(flex: 15, child: Container(color: zuluappSECONDARYolor)),
                    Expanded(flex: 10, child: Container(color: zuluappGreenColor500)),
                    Expanded(flex: 45, child: Container(color: isDark ? Colors.white10 : Colors.black12)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildLegendItem('Media (360MB)', zuluappPRIMARYcolor),
                _buildLegendItem('Docs (180MB)', zuluappSECONDARYolor),
                _buildLegendItem('System (120MB)', zuluappGreenColor500),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 10, color: zuluappGrey)),
      ],
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(authProvider.notifier).logout();
              context.go('/phone');
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showThemeDialog(BuildContext context, ThemeNotifier notifier, ThemeMode current, bool isDark) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildThemeOption(context, 'Light', ThemeMode.light, current, notifier, isDark),
            _buildThemeOption(context, 'Dark', ThemeMode.dark, current, notifier, isDark),
            _buildThemeOption(context, 'System Default', ThemeMode.system, current, notifier, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption(
    BuildContext context,
    String label,
    ThemeMode mode,
    ThemeMode current,
    ThemeNotifier notifier,
    bool isDark,
  ) {
    return RadioListTile<ThemeMode>(
      title: Text(label, style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
      value: mode,
      groupValue: current,
      activeColor: zuluappPRIMARYcolor,
      onChanged: (value) {
        if (value != null) {
          notifier.setThemeMode(value);
        }
        Navigator.pop(context);
      },
    );
  }
}
