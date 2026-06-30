import 'dart:async';
import 'package:flutter_riverpod/legacy.dart';
import 'package:dio/dio.dart';
import '../models/country_model.dart';
import '../app_constants.dart';

class AuthState {
  final CountryModel selectedCountry;
  final String phoneNumber;
  final bool isLoading;
  final bool isVerificationCodeSent;
  final int timerCountdown;
  final String verificationError;
  final bool isLoggedIn;
  final String currentOtp;

  AuthState({
    required this.selectedCountry,
    this.phoneNumber = '',
    this.isLoading = false,
    this.isVerificationCodeSent = false,
    this.timerCountdown = 0,
    this.verificationError = '',
    this.isLoggedIn = false,
    this.currentOtp = '',
  });

  AuthState copyWith({
    CountryModel? selectedCountry,
    String? phoneNumber,
    bool? isLoading,
    bool? isVerificationCodeSent,
    int? timerCountdown,
    String? verificationError,
    bool? isLoggedIn,
    String? currentOtp,
  }) {
    return AuthState(
      selectedCountry: selectedCountry ?? this.selectedCountry,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isLoading: isLoading ?? this.isLoading,
      isVerificationCodeSent: isVerificationCodeSent ?? this.isVerificationCodeSent,
      timerCountdown: timerCountdown ?? this.timerCountdown,
      verificationError: verificationError ?? this.verificationError,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      currentOtp: currentOtp ?? this.currentOtp,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier()
      : super(AuthState(
          selectedCountry: CountryModel.allCountries.firstWhere(
            (c) => c.isoCode == DEFAULT_COUNTTRYCODE_ISO,
            orElse: () => const CountryModel(name: 'United Kingdom', isoCode: 'GB', dialCode: '+44'),
          ),
        ));

  Timer? _timer;

  void selectCountry(CountryModel country) {
    state = state.copyWith(selectedCountry: country);
  }

  void updatePhoneNumber(String value) {
    state = state.copyWith(phoneNumber: value);
  }

  Future<void> autoFetchCountryCode() async {
    try {
      final response = await Dio().get('http://ip-api.com/json').timeout(const Duration(seconds: 3));
      if (response.statusCode == 200 && response.data != null) {
        final countryCode = response.data['countryCode'] as String?;
        if (countryCode != null) {
          final matched = CountryModel.allCountries.firstWhere(
            (c) => c.isoCode.toLowerCase() == countryCode.toLowerCase(),
            orElse: () => state.selectedCountry,
          );
          state = state.copyWith(selectedCountry: matched);
        }
      }
    } catch (e) {
      // Graceful fallback to UK default
    }
  }

  void startResendTimer() {
    _timer?.cancel();
    state = state.copyWith(timerCountdown: 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.timerCountdown > 0) {
        state = state.copyWith(timerCountdown: state.timerCountdown - 1);
      } else {
        _timer?.cancel();
      }
    });
  }

  Future<bool> sendVerificationCode() async {
    state = state.copyWith(isLoading: true, verificationError: '');
    await Future.delayed(const Duration(seconds: 1)); // Simulate server hit
    state = state.copyWith(
      isLoading: false,
      isVerificationCodeSent: true,
    );
    startResendTimer();
    return true;
  }

  Future<bool> verifyOtp(String code) async {
    state = state.copyWith(isLoading: true, verificationError: '');
    await Future.delayed(const Duration(seconds: 1)); // Simulate server check
    if (code == '123456' || code.length == 6) {
      state = state.copyWith(
        isLoading: false,
        isLoggedIn: true,
        currentOtp: code,
      );
      return true;
    } else {
      state = state.copyWith(
        isLoading: false,
        verificationError: 'Invalid code. Enter 123456 or any 6-digit.',
      );
      return false;
    }
  }

  void logout() {
    _timer?.cancel();
    state = AuthState(
      selectedCountry: CountryModel.allCountries.firstWhere(
        (c) => c.isoCode == DEFAULT_COUNTTRYCODE_ISO,
        orElse: () => const CountryModel(name: 'United Kingdom', isoCode: 'GB', dialCode: '+44'),
      ),
      isLoggedIn: false,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
