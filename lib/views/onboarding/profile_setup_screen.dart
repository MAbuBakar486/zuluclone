import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../services/localization_service.dart';
import '../../viewmodels/auth_viewmodel.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  String? _avatarUrl;
  bool _isNameEmpty = true;

  @override
  void initState() {
    super.initState();
    final persistedName = ref.read(authProvider).name;
    _nameController.text = persistedName;
    _isNameEmpty = persistedName.trim().isEmpty;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _onNameChanged(String val) {
    setState(() {
      _isNameEmpty = val.trim().isEmpty;
    });
  }

  Future<void> _pickAvatar() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Wrap(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Profile Photo',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? zuluappWhite : zuluappBlack,
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.camera_alt, color: zuluappPRIMARYcolor),
                  title: Text('Camera', style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _avatarUrl = 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150';
                    });
                  },
                ),
                ListTile(
                  leading: Icon(Icons.photo_library, color: zuluappPRIMARYcolor),
                  title: Text('Gallery', style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _avatarUrl = 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150';
                    });
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _complete() {
    if (_nameController.text.trim().isEmpty) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          localization.translate('profile'),
          style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              Center(
                child: GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: zuluappSECONDARYolor.withOpacity(0.2),
                        backgroundImage: _avatarUrl != null
                            ? NetworkImage(_avatarUrl!)
                            : null,
                        child: _avatarUrl == null
                            ? Icon(
                                Icons.add_a_photo,
                                size: 36,
                                color: zuluappPRIMARYcolor,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: zuluappPRIMARYcolor,
                          child: const Icon(
                            Icons.edit,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _nameController,
                onChanged: _onNameChanged,
                style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
                decoration: InputDecoration(
                  labelText: localization.translate('enter_fullname'),
                  labelStyle: TextStyle(color: zuluappGrey),
                  hintText: localization.translate('name_hint'),
                  hintStyle: TextStyle(color: zuluappGrey.withOpacity(0.5)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: zuluappGrey.withOpacity(0.5), width: 1.5),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: zuluappPRIMARYcolor, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _usernameController,
                maxLength: 20,
                style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
                decoration: InputDecoration(
                  labelText: 'Username (optional)',
                  labelStyle: TextStyle(color: zuluappGrey),
                  hintText: 'e.g. aamir_dev',
                  hintStyle: TextStyle(color: zuluappGrey.withOpacity(0.5)),
                  counterStyle: TextStyle(color: zuluappGrey),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: zuluappGrey.withOpacity(0.5), width: 1.5),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: zuluappPRIMARYcolor, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _isNameEmpty ? null : _complete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: zuluappPRIMARYcolor,
                  foregroundColor: zuluappWhite,
                  disabledBackgroundColor: zuluappPRIMARYcolor.withOpacity(0.4),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Next',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
