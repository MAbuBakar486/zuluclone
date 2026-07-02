import 'dart:async';
import 'package:flutter_riverpod/legacy.dart';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/country_model.dart';
import '../app_constants.dart';

class AuthState {
  final CountryModel selectedCountry;
  final String phoneNumber;
  final String name;
  final bool isLoading;
  final bool isVerificationCodeSent;
  final int timerCountdown;
  final String verificationError;
  final bool isLoggedIn;
  final String currentOtp;

  AuthState({
    required this.selectedCountry,
    this.phoneNumber = '',
    this.name = '',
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
    String? name,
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
      name: name ?? this.name,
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
  final _storage = const FlutterSecureStorage();

  AuthNotifier()
      : super(AuthState(
          selectedCountry: CountryModel.allCountries.firstWhere(
            (c) => c.isoCode == DEFAULT_COUNTTRYCODE_ISO,
            orElse: () => const CountryModel(name: 'United Kingdom', isoCode: 'GB', dialCode: '+44'),
          ),
        )) {
    checkLoginStatus();
  }

  Future<void> checkLoginStatus() async {
    try {
      final isLoggedInStr = await _storage.read(key: 'isLoggedIn');
      final phone = await _storage.read(key: 'phoneNumber');
      final name = await _storage.read(key: 'name');
      if (isLoggedInStr == 'true') {
        state = state.copyWith(
          isLoggedIn: true,
          phoneNumber: phone ?? '',
          name: name ?? '',
        );
      }
    } catch (e) {
      // Graceful fallback
    }
  }

  void updateName(String value) {
    state = state.copyWith(name: value);
  }

  Timer? _timer;

  void selectCountry(CountryModel country) {
    state = state.copyWith(selectedCountry: country);
  }

  void updatePhoneNumber(String value) {
    state = state.copyWith(phoneNumber: value);
  }

  Future<void> autoFetchCountryCode() async {
    // 1. Try GPS Location based detection first (optimized for speed)
    try {
      final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      final status = await Permission.locationWhenInUse.status;
      
      if (isServiceEnabled && status.isGranted) {
        Position? position = await Geolocator.getLastKnownPosition();
        
        // If no last known, try a very quick current position check
        position ??= await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.lowest,
          timeLimit: const Duration(seconds: 3),
        ).catchError((_) => null);

        if (position != null) {
          final response = await Dio()
              .get('https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=${position.latitude}&longitude=${position.longitude}&localityLanguage=en')
              .timeout(const Duration(seconds: 4));
              
          if (response.statusCode == 200 && response.data != null) {
            final countryCode = response.data['countryCode'] as String?;
            if (countryCode != null && countryCode.isNotEmpty) {
              _updateSelectedCountry(countryCode);
              print('Detected country via GPS: $countryCode');
              return; 
            }
          }
        }
      }
    } catch (e) {
      print('GPS detection skipped/failed: $e');
    }

    // 2. Fallback to IP-based lookup with multiple services
    final ipServices = [
      {'url': 'http://ip-api.com/json', 'key': 'countryCode'},
      {'url': 'https://ipapi.co/json/', 'key': 'country_code'},
      {'url': 'https://ipinfo.io/json', 'key': 'country'},
    ];

    for (var service in ipServices) {
      try {
        final response = await Dio().get(service['url']!).timeout(const Duration(seconds: 5));
        if (response.statusCode == 200 && response.data != null) {
          final countryCode = response.data[service['key']] as String?;
          if (countryCode != null && countryCode.isNotEmpty) {
            _updateSelectedCountry(countryCode);
            print('Detected country via IP (${service['url']}): $countryCode');
            return;
          }
        }
      } catch (e) {
        print('IP fetch failed for ${service['url']}: $e');
      }
    }
  }

  void _updateSelectedCountry(String countryCode) {
    final matched = CountryModel.allCountries.firstWhere(
      (c) => c.isoCode.toUpperCase() == countryCode.toUpperCase(),
      orElse: () => state.selectedCountry,
    );
    state = state.copyWith(selectedCountry: matched);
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
      try {
        await _storage.write(key: 'isLoggedIn', value: 'true');
        await _storage.write(key: 'phoneNumber', value: state.phoneNumber);
        await _storage.write(key: 'name', value: state.name);
      } catch (e) {
        // Safe write error fallback
      }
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

  void logout() async {
    _timer?.cancel();
    try {
      await _storage.delete(key: 'isLoggedIn');
      await _storage.delete(key: 'phoneNumber');
      await _storage.delete(key: 'name');
    } catch (e) {
      // Safe delete error fallback
    }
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
