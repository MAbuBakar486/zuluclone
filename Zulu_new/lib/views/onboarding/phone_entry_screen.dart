import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../widgets/country_picker_sheet.dart';

class PhoneEntryScreen extends ConsumerStatefulWidget {
  const PhoneEntryScreen({super.key});

  @override
  ConsumerState<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends ConsumerState<PhoneEntryScreen> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isPhoneValid = false;
  bool _isNameValid = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _validate() {
    final phone = _phoneController.text.trim();
    final name = _nameController.text.trim();
    setState(() {
      _isPhoneValid = phone.length >= 7 && phone.length <= 15 && RegExp(r'^[0-9]+$').hasMatch(phone);
      _isNameValid = name.isNotEmpty;
    });
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CountryPickerSheet(
        onSelected: (country) {
          ref.read(authProvider.notifier).selectCountry(country);
        },
      ),
    );
  }

  Future<void> _submit() async {
    if (!_isPhoneValid || !_isNameValid) return;
    ref.read(authProvider.notifier).updatePhoneNumber(_phoneController.text.trim());
    ref.read(authProvider.notifier).updateName(_nameController.text.trim());
    final success = await ref.read(authProvider.notifier).sendVerificationCode();
    if (success && mounted) {
      context.go('/otp');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authProvider);
    final themeMode = ref.watch(themeProvider);
    final isSystemDark = MediaQuery.of(context).platformBrightness == Brightness.dark;
    final currentlyDark = themeMode == ThemeMode.dark || (themeMode == ThemeMode.system && isSystemDark);

    return Scaffold(
      backgroundColor: currentlyDark ? zuluappBACKGROUNDcolorDarkMode : const Color(0xfff4f5f6),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Top Dark background section
                Container(
                  height: MediaQuery.of(context).size.height * 0.42,
                  width: double.infinity,
                  color: currentlyDark ? const Color(0xff1a242d) : const Color(0xff3f4c5e),
                  child: Stack(
                    children: [
                      // Circular decorations
                      Positioned(
                        top: -60,
                        left: -60,
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.04),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -30,
                        right: -30,
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.04),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 60,
                        right: -80,
                        child: Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.04),
                          ),
                        ),
                      ),
                      
                      // Theme Toggle (Moon/Sun) in top right
                      Positioned(
                        top: 40,
                        right: 20,
                        child: CircleAvatar(
                          backgroundColor: Colors.white.withOpacity(0.1),
                          child: IconButton(
                            icon: Icon(
                              currentlyDark ? Icons.wb_sunny_outlined : Icons.nightlight_round_outlined,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              ref.read(themeProvider.notifier).toggleTheme(!currentlyDark);
                            },
                          ),
                        ),
                      ),
                      
                      // Centered Circular Avatar
                      Align(
                        alignment: const Alignment(0, -0.15),
                        child: Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withOpacity(0.2), width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 15,
                                offset: const Offset(0, 5),
                              )
                            ],
                            image: const DecorationImage(
                              image: AssetImage(SplashPath),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Content overlapping card starting below top header
                Padding(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).size.height * 0.35,
                    left: 24,
                    right: 24,
                  ),
                  child: Column(
                    children: [
                      // Card Container
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                        decoration: BoxDecoration(
                          color: currentlyDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Mobile Number Field Group
                            Container(
                              height: 58,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: currentlyDark ? Colors.white24 : Colors.grey.shade300,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: _showCountryPicker,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.arrow_drop_down,
                                            color: zuluappGrey,
                                          ),
                                          const SizedBox(width: 4),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(2),
                                            child: Image.asset(
                                              state.selectedCountry.flagAsset,
                                              width: 25,
                                              height: 18,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) =>
                                                  Icon(Icons.flag, color: zuluappGrey, size: 20),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            state.selectedCountry.dialCode,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: currentlyDark ? zuluappWhite : zuluappBlack,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 28,
                                    color: currentlyDark ? Colors.white24 : Colors.grey.shade300,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      onChanged: (_) => _validate(),
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: currentlyDark ? zuluappWhite : zuluappBlack,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Mobile Number',
                                        hintStyle: TextStyle(
                                          color: zuluappGrey.withOpacity(0.5),
                                          fontSize: 15,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // Name Field Group - Show only for new users
                            if (state.isNewUser)
                              Container(
                                height: 58,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: currentlyDark ? Colors.white24 : Colors.grey.shade300,
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: Icon(
                                        Icons.person_outline,
                                        color: zuluappGrey,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 28,
                                      color: currentlyDark ? Colors.white24 : Colors.grey.shade300,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextField(
                                        controller: _nameController,
                                        keyboardType: TextInputType.name,
                                        onChanged: (val) {
                                          ref.read(authProvider.notifier).updateName(val);
                                          _validate();
                                        },
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: currentlyDark ? zuluappWhite : zuluappBlack,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'Enter your name',
                                          hintStyle: TextStyle(
                                            color: zuluappGrey.withOpacity(0.5),
                                            fontSize: 15,
                                          ),
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            
                            if (state.isNewUser) const SizedBox(height: 20),
                            
                            if (!state.isNewUser && state.name.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 20, top: 10),
                                child: Text(
                                  'Welcome back, ${state.name}!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: zuluappPRIMARYcolor,
                                  ),
                                ),
                              ),

                            Text(
                              'Send an SMS Code to verify your number',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: zuluappGrey,
                              ),
                            ),
                            
                            const SizedBox(height: 24),
                            
                            if (state.verificationError.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Text(
                                  state.verificationError,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ),

                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _isPhoneValid && (state.isNewUser ? _isNameValid : true) && !state.isLoading ? _submit : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: zuluappcyanColor500,
                                  foregroundColor: Colors.black,
                                  disabledBackgroundColor: zuluappcyanColor500.withOpacity(0.4),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: state.isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                                        ),
                                      )
                                    : const Text(
                                        'Send Verification Code',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Terms & Conditions Below Card
                      Column(
                        children: [
                          Text(
                            'By continuing, you agree with the',
                            style: TextStyle(
                              fontSize: 12,
                              color: zuluappGrey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: () {},
                                child: Text(
                                  'Terms & Conditions',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: currentlyDark ? zuluappWhite : zuluappPRIMARYcolor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                ' ◦ ',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: zuluappGrey,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {},
                                child: Text(
                                  'Privacy Policy',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: currentlyDark ? zuluappWhite : zuluappPRIMARYcolor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
