import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../services/localization_service.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(6, (index) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (index) => FocusNode());
  Timer? _autofillTimer;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _autofillTimer?.cancel();
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startAutofillSimulation() {
    _autofillTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      const mockCode = '123456';
      for (int i = 0; i < 6; i++) {
        _controllers[i].text = mockCode[i];
      }
      _verify(mockCode);
    });
  }

  Future<void> _verify(String code) async {
    final success = await ref.read(authProvider.notifier).verifyOtp(code);
    if (success && mounted) {
      context.go('/home');
    }
  }

  void _onOtpChanged(String value, int index) {
    if (value.isNotEmpty) {
      ref.read(authProvider.notifier).clearError();
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        final code = _controllers.map((c) => c.text).join();
        if (code.length == 6) {
          _verify(code);
        }
      }
    } else {
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
    }
  }

  void _resend() {
    ref.read(authProvider.notifier).sendVerificationCode();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authProvider);
    final localization = ref.watch(localizationProvider);
    final themeMode = ref.watch(themeProvider);
    final isSystemDark = MediaQuery.of(context).platformBrightness == Brightness.dark;
    final currentlyDark = themeMode == ThemeMode.dark || (themeMode == ThemeMode.system && isSystemDark);
    final fullNumber = '${state.selectedCountry.dialCode} ${state.phoneNumber}';

    return Scaffold(
      backgroundColor: currentlyDark ? zuluappBACKGROUNDcolorDarkMode : const Color(0xfff4f5f6),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Top Dark background section (matching PhoneEntryScreen)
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
                      
                      // Back Button on Top Left
                      Positioned(
                        top: 40,
                        left: 10,
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => context.go('/phone'),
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
                            // 6-digit OTP fields
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(6, (index) {
                                return Flexible(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    height: 56,
                                    child: TextField(
                                      controller: _controllers[index],
                                      focusNode: _focusNodes[index],
                                      onChanged: (val) => _onOtpChanged(val, index),
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.center,
                                      maxLength: 1,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: currentlyDark ? zuluappWhite : zuluappBlack,
                                      ),
                                      decoration: InputDecoration(
                                        counterText: '',
                                        fillColor: currentlyDark
                                            ? Colors.white.withOpacity(0.05)
                                            : const Color(0xfff4f5f6),
                                        filled: true,
                                        contentPadding: EdgeInsets.zero,
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: BorderSide(
                                            color: currentlyDark ? Colors.white10 : Colors.grey.shade200,
                                            width: 1.5,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: BorderSide(
                                            color: zuluappcyanColor500,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // Text instructions
                            Text(
                              'Enter SMS Code sent to $fullNumber',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: zuluappGrey,
                                height: 1.4,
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

                            // Verify Code Button
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: state.isLoading
                                    ? null
                                    : () {
                                        final code = _controllers.map((c) => c.text).join();
                                        if (code.length == 6) {
                                          _verify(code);
                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(localization.translate('correctotp'))),
                                          );
                                        }
                                      },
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
                                        'Verify Code',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // Timer/Resend options
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Resend code in ',
                                  style: TextStyle(color: zuluappGrey, fontSize: 13),
                                ),
                                state.timerCountdown > 0
                                    ? Text(
                                        '00:${state.timerCountdown.toString().padLeft(2, '0')}',
                                        style: TextStyle(
                                          color: currentlyDark ? zuluappWhite : zuluappBlack,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    : GestureDetector(
                                        onTap: _resend,
                                        child: Text(
                                          'Resend OTP',
                                          style: TextStyle(
                                            color: zuluappPRIMARYcolor,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                              ],
                            ),
                          ],
                        ),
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
