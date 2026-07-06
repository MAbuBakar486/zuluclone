import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app_constants.dart';
import '../../../services/mock_data_service.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/theme_viewmodel.dart';
import '../../../widgets/contact_avatar.dart';
import '../../../services/localization_service.dart';
import '../../../models/user_model.dart';

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});

  static const double _cardRadius = 20;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeNotifier = ref.read(themeProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final localization = ref.watch(localizationProvider);
    final userProfile = ref.watch(userProfileProvider);
    
    return userProfile.when(
      data: (user) {
        final profile = user ?? MockDataService.currentUser;
        return Container(
          color: isDark ? zuluappBACKGROUNDcolorDarkMode : const Color(0xFFF2F4F7),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(top: 10, bottom: 28),
            children: [
              // Profile Card
              _bubblyCard(
                isDark: isDark,
                child: InkWell(
                  onTap: () => context.push('/profile-detail'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                    child: Row(
                      children: [
                        ContactAvatar(user: profile, radius: 35, heroTag: 'profile_avatar'),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: _titleTextStyle(isDark),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.about.isNotEmpty ? profile.about : profile.phoneNumber,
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
                        IconButton(
                          onPressed: () => context.push('/profile-detail'),
                          icon: Icon(Icons.edit, color: zuluappPRIMARYcolor, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Account
              _bubblyCard(
                isDark: isDark,
                child: _buildSettingsTile(
                  icon: Icons.key_outlined,
                  title: 'Account',
                  subtitle: 'Security notifications, change number',
                  isDark: isDark,
                  onTap: () {},
                ),
              ),

              // Privacy
              _bubblyCard(
                isDark: isDark,
                child: _buildSettingsTile(
                  icon: Icons.lock_outline_rounded,
                  title: 'Privacy',
                  subtitle: 'Block contacts, disappearing messages',
                  isDark: isDark,
                  onTap: () {},
                ),
              ),

              // Theme & Wallpapers
              _bubblyCard(
                isDark: isDark,
                child: _buildSettingsTile(
                  icon: Icons.palette_outlined,
                  title: 'Theme & Wallpapers',
                  subtitle: 'Theme: ${themeMode.name.toUpperCase()}',
                  isDark: isDark,
                  onTap: () => _showThemeDialog(context, themeNotifier, themeMode, isDark),
                ),
              ),

              // Notifications
              _bubblyCard(
                isDark: isDark,
                child: _buildSettingsTile(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifications',
                  subtitle: 'Message, group & call tones',
                  isDark: isDark,
                  onTap: () {},
                ),
              ),

              // Help
              _bubblyCard(
                isDark: isDark,
                child: _buildSettingsTile(
                  icon: Icons.help_outline_rounded,
                  title: 'Help',
                  subtitle: 'Help center, contact us, privacy policy',
                  isDark: isDark,
                  onTap: () {},
                ),
              ),

              // Share
              _bubblyCard(
                isDark: isDark,
                child: _buildSettingsTile(
                  icon: Icons.people_outline_rounded,
                  title: localization.translate('share'),
                  subtitle: 'Share App with friends',
                  isDark: isDark,
                  onTap: () {},
                ),
              ),

              // Logout
              _bubblyCard(
                isDark: isDark,
                child: _buildSettingsTile(
                  icon: Icons.logout_rounded,
                  title: localization.translate('logout'),
                  subtitle: 'Log out from ZuluApp',
                  isDark: isDark,
                  textColor: zuluappREDbuttonColor,
                  onTap: () => _showLogoutDialog(context, ref),
                ),
              ),

              // const SizedBox(height: 20),
              // Center(
              //   child: Column(
              //     children: [
              //       Icon(Icons.lock, size: 14, color: zuluappGrey),
              //       const SizedBox(height: 4),
              //       Text(
              //         localization.translate('encryptionshort'),
              //         style: TextStyle(color: zuluappGrey, fontSize: 12),
              //       ),
              //     ],
              //   ),
              // ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  Widget _bubblyCard({required Widget child, required bool isDark}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: isDark ? zuluappDIALOGColorDarkMode : zuluappCONTAINERboxColorLightMode,
        elevation: isDark ? 0 : 0.5,
        borderRadius: BorderRadius.circular(_cardRadius),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  Widget _leadingIcon(IconData icon, {double size = 22}) {
    return Container(
      width: 42,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: zuluappPRIMARYcolor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        color: zuluappPRIMARYcolor.withOpacity(0.9),
        size: size,
      ),
    );
  }

  TextStyle _titleTextStyle(bool isDark) {
    return TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: isDark ? zuluappWhite : zuluappBlack,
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      leading: _leadingIcon(icon),
      title: Text(
        title,
        style: _titleTextStyle(isDark).copyWith(color: textColor),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          subtitle,
          style: TextStyle(color: zuluappGrey, fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      trailing: Icon(Icons.chevron_right, size: 20, color: zuluappGrey.withOpacity(0.5)),
    );
  }

  Widget _buildStorageSection(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _leadingIcon(Icons.pie_chart_outline, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    'Storage',
                    style: _titleTextStyle(isDark),
                  ),
                ],
              ),
              Text(
                '1.2 GB / 64 GB',
                style: TextStyle(fontSize: 12, color: zuluappGrey, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 6,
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
        ],
      ),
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
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/phone');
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
