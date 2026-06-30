import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/country_picker_sheet.dart';
import '../../services/localization_service.dart';

class PhoneEntryScreen extends ConsumerStatefulWidget {
  const PhoneEntryScreen({super.key});

  @override
  ConsumerState<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends ConsumerState<PhoneEntryScreen> {
  final _phoneController = TextEditingController();
  bool _isValid = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _validate(String val) {
    setState(() {
      _isValid = val.length >= 7 && val.length <= 15 && RegExp(r'^[0-9]+$').hasMatch(val);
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
    if (!_isValid) return;
    ref.read(authProvider.notifier).updatePhoneNumber(_phoneController.text);
    final success = await ref.read(authProvider.notifier).sendVerificationCode();
    if (success && mounted) {
      context.go('/otp');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(authProvider);
    final localization = ref.watch(localizationProvider);

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              Text(
                localization.translate('enter_mobilenumber'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? zuluappWhite : zuluappPRIMARYcolor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                localization.translate('sendsmscode'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: zuluappGrey,
                ),
              ),
              const SizedBox(height: 40),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: _showCountryPicker,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: zuluappPRIMARYcolor,
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: Image.asset(
                              state.selectedCountry.flagAsset,
                              width: 28,
                              height: 18,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Icon(Icons.flag, color: zuluappGrey, size: 20),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            state.selectedCountry.dialCode,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? zuluappWhite : zuluappBlack,
                            ),
                          ),
                          Icon(
                            Icons.arrow_drop_down,
                            color: zuluappGrey,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      onChanged: _validate,
                      style: TextStyle(
                        fontSize: 18,
                        color: isDark ? zuluappWhite : zuluappBlack,
                      ),
                      decoration: InputDecoration(
                        hintText: '00000 00000',
                        hintStyle: TextStyle(color: zuluappGrey.withOpacity(0.5)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: zuluappGrey.withOpacity(0.5), width: 1.5),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: zuluappPRIMARYcolor, width: 2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_phoneController.text.isNotEmpty && !_isValid)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    localization.translate('validnum'),
                    style: TextStyle(color: zuluappREDbuttonColor, fontSize: 13),
                  ),
                ),
              const Spacer(),
              Column(
                children: [
                  Text(
                    'Carrier SMS charges may apply.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: zuluappGrey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      Text(
                        '${localization.translate('agree')} ',
                        style: TextStyle(fontSize: 11, color: zuluappGrey),
                      ),
                      GestureDetector(
                        onTap: () {},
                        child: Text(
                          localization.translate('tnc'),
                          style: TextStyle(fontSize: 11, color: zuluappPRIMARYcolor, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        ' & ',
                        style: TextStyle(fontSize: 11, color: zuluappGrey),
                      ),
                      GestureDetector(
                        onTap: () {},
                        child: Text(
                          localization.translate('pp'),
                          style: TextStyle(fontSize: 11, color: zuluappPRIMARYcolor, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isValid && !state.isLoading ? _submit : null,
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
                        localization.translate('sendverf'),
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
