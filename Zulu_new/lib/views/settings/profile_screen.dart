import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../../app_constants.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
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
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _aboutController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  Future<void> _updateProfile(String field, String value) async {
    setState(() => _isUpdating = true);
    try {
      final authState = ref.read(authProvider);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(authState.phoneNumber)
          .update({field: value});
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      // In a real app, you would upload to Firebase Storage first.
      // For now, we'll just log that we picked an image.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image upload would happen here (Requires Firebase Storage setup)')),
      );
    }
  }

  void _showQrCodeSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: zuluappGrey.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Personal QR Code',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? zuluappWhite : zuluappBlack,
                  ),
                ),
                const SizedBox(height: 25),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      )
                    ],
                  ),
                  child: Icon(
                    Icons.qr_code_2_rounded,
                    size: 200,
                    color: zuluappBlack,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Scan this code to start a secure chat with me on $Appname',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: zuluappGrey, fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: zuluappPRIMARYcolor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 56),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);
    final userProfile = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : const Color(0xFFF8F9FA),
      body: userProfile.when(
        data: (user) {
          if (user == null) return const Center(child: Text('User not found'));
          
          if (!_isEditingName) _nameController.text = user.name;
          if (!_isEditingAbout) _aboutController.text = user.about;

          return CustomScrollView(
            slivers: [
              // Beautiful dynamic app bar
              SliverAppBar(
                expandedHeight: 120,
                pinned: true,
                stretch: true,
                backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
                flexibleSpace: FlexibleSpaceBar(
                  centerTitle: true,
                  title: Text(
                    localization.translate('profile'),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Column(
                  children: [
                    const SizedBox(height: 32),
                    
                    // Avatar Section
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: zuluappPRIMARYcolor.withOpacity(0.2), width: 4),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 15,
                                  offset: const Offset(0, 5),
                                )
                              ],
                            ),
                            child: Hero(
                              tag: 'profile_avatar',
                              child: ContactAvatar(user: user, radius: 70),
                            ),
                          ),
                          Positioned(
                            bottom: 5,
                            right: 5,
                            child: GestureDetector(
                              onTap: _pickImage,
                              child: CircleAvatar(
                                radius: 22,
                                backgroundColor: zuluappPRIMARYcolor,
                                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    Text(
                      user.phoneNumber,
                      style: TextStyle(
                        fontSize: 14,
                        color: zuluappGrey,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                    
                    const SizedBox(height: 40),

                    // Info Sections
                    _buildPrettyCard(
                      isDark: isDark,
                      child: Column(
                        children: [
                          _buildEditableItem(
                            label: 'Name',
                            controller: _nameController,
                            isEditing: _isEditingName,
                            icon: Icons.person_rounded,
                            isDark: isDark,
                            onEditToggle: () {
                              if (_isEditingName) {
                                _updateProfile('name', _nameController.text.trim());
                              }
                              setState(() => _isEditingName = !_isEditingName);
                            },
                          ),
                          _buildDivider(isDark),
                          _buildEditableItem(
                            label: 'About',
                            controller: _aboutController,
                            isEditing: _isEditingAbout,
                            icon: Icons.info_outline_rounded,
                            isDark: isDark,
                            onEditToggle: () {
                              if (_isEditingAbout) {
                                _updateProfile('about', _aboutController.text.trim());
                              }
                              setState(() => _isEditingAbout = !_isEditingAbout);
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Read-only Phone Section
                    _buildPrettyCard(
                      isDark: isDark,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.phone_iphone_rounded, color: Colors.orange, size: 24),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Phone Number',
                                    style: TextStyle(color: zuluappGrey, fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    user.phoneNumber,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? zuluappWhite : zuluappBlack,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: zuluappGrey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'READ ONLY',
                                style: TextStyle(color: zuluappGrey, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // QR Code Section
                    _buildPrettyCard(
                      isDark: isDark,
                      child: ListTile(
                        onTap: _showQrCodeSheet,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.qr_code_rounded, color: Colors.blue, size: 24),
                        ),
                        title: Text(
                          'My Contact QR Code',
                          style: TextStyle(
                            color: isDark ? zuluappWhite : zuluappBlack,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Text('Scan to share profile instantly', style: TextStyle(color: zuluappGrey, fontSize: 12)),
                        trailing: Icon(Icons.chevron_right_rounded, color: zuluappGrey),
                      ),
                    ),
                    
                    const SizedBox(height: 48),
                    if (_isUpdating)
                      const CircularProgressIndicator(),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildPrettyCard({required Widget child, required bool isDark}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? zuluappDIALOGColorDarkMode : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: child,
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 64,
      color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
    );
  }

  Widget _buildEditableItem({
    required String label,
    required TextEditingController controller,
    required bool isEditing,
    required IconData icon,
    required bool isDark,
    required VoidCallback onEditToggle,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: zuluappPRIMARYcolor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: zuluappPRIMARYcolor, size: 24),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: zuluappGrey, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                isEditing
                    ? TextField(
                        controller: controller,
                        autofocus: true,
                        style: TextStyle(
                          color: isDark ? zuluappWhite : zuluappBlack,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappPRIMARYcolor.withOpacity(0.5))),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappPRIMARYcolor)),
                        ),
                      )
                    : Text(
                        controller.text,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? zuluappWhite : zuluappBlack,
                        ),
                      ),
              ],
            ),
          ),
          IconButton(
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: isEditing ? zuluappGreenColor500.withOpacity(0.1) : Colors.transparent,
              child: Icon(
                isEditing ? Icons.check_circle_rounded : Icons.edit_rounded,
                color: isEditing ? zuluappGreenColor500 : zuluappGrey.withOpacity(0.6),
                size: 20,
              ),
            ),
            onPressed: onEditToggle,
          ),
        ],
      ),
    );
  }
}
