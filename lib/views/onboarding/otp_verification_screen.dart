import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../viewmodels/auth_viewmodel.dart';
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
    _startAutofillSimulation();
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
    _autofillTimer = Timer(const Duration(seconds: 3), () {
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
      context.go('/setup-profile');
    }
  }

  void _onOtpChanged(String value, int index) {
    if (value.isNotEmpty) {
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
    _startAutofillSimulation();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(authProvider);
    final localization = ref.watch(localizationProvider);
    final fullNumber = '${state.selectedCountry.dialCode} ${state.phoneNumber}';

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDark ? zuluappWhite : zuluappBlack),
          onPressed: () => context.go('/phone'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                localization.translate('verify_otp'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? zuluappWhite : zuluappPRIMARYcolor,
                ),
              ),
              const SizedBox(height: 12),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(fontSize: 15, color: zuluappGrey, height: 1.4),
                  children: [
                    TextSpan(text: localization.translate('enter_verfcode')),
                    TextSpan(
                      text: fullNumber,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? zuluappWhite : zuluappBlack,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => context.go('/phone'),
                child: Text(
                  'Wrong number? Edit',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: zuluappPRIMARYcolor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 45,
                    height: 55,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      onChanged: (val) => _onOtpChanged(val, index),
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? zuluappWhite : zuluappBlack,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: zuluappGrey.withOpacity(0.4), width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: zuluappPRIMARYcolor, width: 2),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              if (state.verificationError.isNotEmpty)
                Text(
                  state.verificationError,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: zuluappREDbuttonColor, fontSize: 13),
                ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Didn\'t receive code? ',
                    style: TextStyle(color: zuluappGrey, fontSize: 14),
                  ),
                  state.timerCountdown > 0
                      ? Text(
                          'Resend in ${state.timerCountdown}s',
                          style: TextStyle(
                            color: zuluappGrey,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : GestureDetector(
                          onTap: _resend,
                          child: Text(
                            'Resend OTP',
                            style: TextStyle(
                              color: zuluappPRIMARYcolor,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                ],
              ),
              const Spacer(),
              ElevatedButton(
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
                  backgroundColor: zuluappPRIMARYcolor,
                  foregroundColor: zuluappWhite,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: state.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        localization.translate('verify_otp'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
