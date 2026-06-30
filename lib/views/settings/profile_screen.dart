import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../services/mock_data_service.dart';
import '../../widgets/contact_avatar.dart';
import '../../services/localization_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _aboutController;
  bool _isEditingName = false;
  bool _isEditingAbout = false;

  @override
  void initState() {
    super.initState();
    final user = MockDataService.currentUser;
    _nameController = TextEditingController(text: user.name);
    _aboutController = TextEditingController(text: user.about);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  void _showQrCodeSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'My QR Code',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? zuluappWhite : zuluappBlack,
                ),
              ),
              const SizedBox(height: 24),
              // Simulated QR code
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.qr_code_2,
                  size: 180,
                  color: zuluappBlack,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Scan this code to add me as a contact on $Appname',
                textAlign: TextAlign.center,
                style: TextStyle(color: zuluappGrey, fontSize: 13),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: zuluappPRIMARYcolor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Close'),
              )
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);
    final user = MockDataService.currentUser;

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: Text(
          localization.translate('profile'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 32),
            // Avatar picker
            Center(
              child: Stack(
                children: [
                  Hero(
                    tag: 'profile_avatar',
                    child: ContactAvatar(user: user, radius: 60),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: zuluappPRIMARYcolor,
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Profile info cards
            _buildProfileCard(
              label: 'Name',
              controller: _nameController,
              isEditing: _isEditingName,
              icon: Icons.person_outline,
              isDark: isDark,
              onEditToggle: () {
                setState(() {
                  _isEditingName = !_isEditingName;
                });
              },
            ),

            _buildProfileCard(
              label: 'About',
              controller: _aboutController,
              isEditing: _isEditingAbout,
              icon: Icons.info_outline,
              isDark: isDark,
              onEditToggle: () {
                setState(() {
                  _isEditingAbout = !_isEditingAbout;
                });
              },
            ),

            // Phone details
            Container(
              color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(Icons.phone_outlined, color: zuluappGrey),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Phone', style: TextStyle(color: zuluappGrey, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          user.phoneNumber,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? zuluappWhite : zuluappBlack,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      context.push('/phone'); // Redirect to phone code change
                    },
                    child: const Text('Change'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            // QR Code button
            ListTile(
              onTap: _showQrCodeSheet,
              leading: Icon(Icons.qr_code, color: zuluappPRIMARYcolor),
              title: Text(
                'My Contact QR Code',
                style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack, fontWeight: FontWeight.bold),
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard({
    required String label,
    required TextEditingController controller,
    required bool isEditing,
    required IconData icon,
    required bool isDark,
    required VoidCallback onEditToggle,
  }) {
    return Container(
      color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: zuluappGrey),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: zuluappGrey, fontSize: 12)),
                const SizedBox(height: 4),
                isEditing
                    ? TextField(
                        controller: controller,
                        autofocus: true,
                        style: TextStyle(
                          color: isDark ? zuluappWhite : zuluappBlack,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      )
                    : Text(
                        controller.text,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? zuluappWhite : zuluappBlack,
                        ),
                      ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(isEditing ? Icons.check : Icons.edit, color: zuluappPRIMARYcolor, size: 20),
            onPressed: onEditToggle,
          ),
        ],
      ),
    );
  }
}
