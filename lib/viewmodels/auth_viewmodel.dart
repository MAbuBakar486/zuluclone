import 'dart:async';
import 'package:flutter_riverpod/legacy.dart';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  final String? verificationId;
  final bool isNewUser;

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
    this.verificationId,
    this.isNewUser = true,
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
    String? verificationId,
    bool? isNewUser,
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
      verificationId: verificationId ?? this.verificationId,
      isNewUser: isNewUser ?? this.isNewUser,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final _storage = const FlutterSecureStorage();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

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
      final user = _auth.currentUser;
      if (user != null) {
        final phone = await _storage.read(key: 'phoneNumber');
        final name = await _storage.read(key: 'name');
        state = state.copyWith(
          isLoggedIn: true,
          phoneNumber: phone ?? user.phoneNumber ?? '',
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
    state = state.copyWith(phoneNumber: value, verificationError: '');
    _checkIfUserExists(value);
  }

  void clearError() {
    state = state.copyWith(verificationError: '');
  }

  Future<void> _checkIfUserExists(String phone) async {
    if (phone.length < 7) return;
    final fullPhone = (state.selectedCountry.dialCode + phone).trim();
    try {
      final doc = await _firestore.collection('users').doc(fullPhone).get();
      if (doc.exists) {
        state = state.copyWith(isNewUser: false, name: doc.data()?['name'] ?? '');
      } else {
        state = state.copyWith(isNewUser: true);
      }
    } catch (e) {
      print('Error checking user existence: $e');
    }
  }

  Future<void> autoFetchCountryCode() async {
    // ... (existing autoFetchCountryCode logic)
    // 1. Try GPS Location based detection first
    try {
      final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (isServiceEnabled && (permission == LocationPermission.whileInUse || permission == LocationPermission.always)) {
        Position? position = await Geolocator.getLastKnownPosition();
        
        // If no last known, try current position with a more reasonable timeout (8s)
        position ??= await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 8),
        ).catchError((_) => null);

        if (position != null) {
          final response = await Dio()
              .get('https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=${position.latitude}&longitude=${position.longitude}&localityLanguage=en')
              .timeout(const Duration(seconds: 5));
              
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

    // 2. Fallback to IP-based lookup (Parallel execution for speed)
    final ipServices = [
      {'url': 'https://ipapi.co/json/', 'key': 'country_code'},
      {'url': 'https://ipinfo.io/json', 'key': 'country'},
      {'url': 'http://ip-api.com/json', 'key': 'countryCode'},
    ];

    print('Attempting IP-based country detection...');
    
    // We try all services and take the first successful one
    try {
      final results = await Future.wait(
        ipServices.map((service) async {
          try {
            final response = await Dio().get(service['url']!).timeout(const Duration(seconds: 8));
            if (response.statusCode == 200 && response.data != null) {
              final code = response.data[service['key']] as String?;
              if (code != null && code.isNotEmpty) return code;
            }
          } catch (_) {}
          return null;
        }),
      );

      final detectedCode = results.firstWhere((element) => element != null, orElse: () => null);
      if (detectedCode != null) {
        _updateSelectedCountry(detectedCode);
        print('Detected country via IP: $detectedCode');
      }
    } catch (e) {
      print('All IP detection services failed: $e');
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
    state = state.copyWith(timerCountdown: 60);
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
    final completer = Completer<bool>();
    final fullPhone = (state.selectedCountry.dialCode + state.phoneNumber).trim();

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: fullPhone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (AuthCredential credential) async {
          await _auth.signInWithCredential(credential);
          await _onUserAuthenticated();
          if (!completer.isCompleted) completer.complete(true);
        },
        verificationFailed: (FirebaseAuthException e) {
          String error = 'Verification failed';
          if (e.code == 'invalid-phone-number') {
            error = 'The provided phone number is not valid.';
          } else if (e.code == 'too-many-requests') {
            error = 'Too many requests. Please try again later.';
          } else {
            error = e.message ?? 'Verification failed';
          }
          state = state.copyWith(isLoading: false, verificationError: error);
          if (!completer.isCompleted) completer.complete(false);
        },
        codeSent: (String verificationId, int? resendToken) {
          state = state.copyWith(
            isLoading: false,
            isVerificationCodeSent: true,
            verificationId: verificationId,
          );
          startResendTimer();
          if (!completer.isCompleted) completer.complete(true);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          state = state.copyWith(verificationId: verificationId);
        },
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, verificationError: e.toString());
      if (!completer.isCompleted) completer.complete(false);
    }

    return completer.future;
  }

  Future<bool> verifyOtp(String code) async {
    if (state.verificationId == null) {
      state = state.copyWith(verificationError: 'Session expired. Please resend code.');
      return false;
    }
    state = state.copyWith(isLoading: true, verificationError: '');

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: state.verificationId!,
        smsCode: code,
      );
      await _auth.signInWithCredential(credential);
      await _onUserAuthenticated();
      return true;
    } on FirebaseAuthException catch (e) {
      String error = 'Invalid code. Please try again.';
      if (e.code == 'invalid-verification-code') {
        error = 'The code you entered is incorrect.';
      } else if (e.code == 'session-expired') {
        error = 'Session expired. Please request a new code.';
      }
      state = state.copyWith(
        isLoading: false,
        verificationError: error,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        verificationError: 'An unexpected error occurred. Please try again.',
      );
      return false;
    }
  }

  Future<void> _onUserAuthenticated() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final fullPhone = user.phoneNumber ?? (state.selectedCountry.dialCode + state.phoneNumber).trim();
    
    final userDoc = _firestore.collection('users').doc(fullPhone);
    final doc = await userDoc.get();

    String finalName = state.name;

    if (!doc.exists) {
      if (finalName.isEmpty) finalName = 'User \${user.uid.substring(0, 4)}';
      await userDoc.set({
        'id': user.uid,
        'name': finalName,
        'phoneNumber': fullPhone,
        'username': finalName.toLowerCase().replaceAll(' ', '_') + DateTime.now().millisecond.toString(),
        'about': 'Hey there! I am using ZuluApp.',
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
        'isOnline': true,
      });
    } else {
      final data = doc.data();
      if (data != null && data['name'] != null) {
        finalName = data['name'];
      }
      await userDoc.update({
        'lastLogin': FieldValue.serverTimestamp(),
        'isOnline': true,
      });
    }

    await _storage.write(key: 'isLoggedIn', value: 'true');
    await _storage.write(key: 'phoneNumber', value: fullPhone);
    await _storage.write(key: 'name', value: finalName);

    state = state.copyWith(
      isLoading: false,
      isLoggedIn: true,
      name: finalName,
      phoneNumber: fullPhone,
    );
  }

  void logout() async {
    _timer?.cancel();
    await _auth.signOut();
    await _storage.deleteAll();
    state = AuthState(
      selectedCountry: state.selectedCountry, // Keep detected country
      isLoggedIn: false,
      isNewUser: true,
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
