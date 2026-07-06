import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show StreamProvider;
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:zulucne/models/country_model.dart';
import 'package:zulucne/app_constants.dart';
import 'package:zulucne/models/user_model.dart';
import 'package:zulucne/services/E2EE/e2ee.dart';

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

  /// Holds the device ID assigned to this install
  String? _myDeviceId;

  AuthNotifier()
      : super(AuthState(
          selectedCountry: CountryModel.allCountries.firstWhere(
            (c) => c.isoCode == DEFAULT_COUNTTRYCODE_ISO,
            orElse: () => const CountryModel(name: 'United Kingdom', isoCode: 'GB', dialCode: '+44'),
          ),
        )) {
    checkLoginStatus();
  }

  // ---------------------------------------------------------------------------
  // Device session helpers
  // ---------------------------------------------------------------------------

  /// Returns this device's unique identifier (cached after first call).
  Future<String> _getDeviceId() async {
    if (_myDeviceId != null) return _myDeviceId!;
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final android = await info.androidInfo;
        _myDeviceId = android.id; // hardware ID
      } else if (Platform.isIOS) {
        final ios = await info.iosInfo;
        _myDeviceId = ios.identifierForVendor ?? ios.name;
      } else {
        _myDeviceId = 'desktop-${DateTime.now().millisecondsSinceEpoch}';
      }
    } catch (_) {
      _myDeviceId = 'device-${DateTime.now().millisecondsSinceEpoch}';
    }
    return _myDeviceId!;
  }

  /// Returns the cached device ID synchronously (only valid after first async call).
  String? get myDeviceId => _myDeviceId;

  /// Firestore stream that emits the `activeDeviceId` field of the current user.
  /// Callers (e.g. HomeLayout) subscribe to this and force sign-out when the
  /// field no longer matches this device.
  Stream<String?> watchActiveDeviceId(String phone) {
    return _firestore
        .collection('users')
        .doc(phone)
        .snapshots()
        .map((snap) => snap.data()?['activeDeviceId']?.toString());
  }

  Future<void> checkLoginStatus() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final phone = await _storage.read(key: 'phoneNumber') ?? user.phoneNumber ?? '';
        final name = await _storage.read(key: 'name');

        // Warm up and cache device ID for session guard
        final myId = await _getDeviceId();

        if (phone.isNotEmpty) {
          // Restore keys if missing from secure storage
          String? privKey = await _storage.read(key: 'privateKey');
          String? pubKey = await _storage.read(key: 'publicKey');

          final doc = await _firestore.collection('users').doc(phone).get();
          if (doc.exists) {
            final data = doc.data() ?? {};
            
            // Restore private/public keys
            final remotePriv = data['privateKey']?.toString();
            final remotePub = data['publicKey']?.toString();
            
            if (remotePriv != null && remotePriv != privKey) {
              privKey = remotePriv;
              await _storage.write(key: 'privateKey', value: remotePriv);
            }
            if (remotePub != null && remotePub != pubKey) {
              pubKey = remotePub;
              await _storage.write(key: 'publicKey', value: remotePub);
            }

            // Sync active device info if not set
            final activeDev = data['activeDeviceId']?.toString();
            if (activeDev == null || activeDev.isEmpty) {
              String deviceName = 'Unknown Device';
              try {
                final info = DeviceInfoPlugin();
                if (Platform.isAndroid) {
                  final a = await info.androidInfo;
                  deviceName = '${a.manufacturer} ${a.model}';
                } else if (Platform.isIOS) {
                  final i = await info.iosInfo;
                  deviceName = i.name;
                }
              } catch (_) {}

              await _firestore.collection('users').doc(phone).update({
                'activeDeviceId': myId,
                'activeDeviceName': deviceName,
              });
            }
          }
        }

        state = state.copyWith(
          isLoggedIn: true,
          phoneNumber: phone,
          name: name ?? '',
        );
      }
    } catch (e) {
      print('Error during checkLoginStatus: $e');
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
        if (position == null) {
          try {
            position = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.low,
                timeLimit: Duration(seconds: 8),
              ),
            );
          } catch (_) {
            position = null;
          }
        }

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
    final deviceId = await _getDeviceId();

    // Fetch a human-readable device name for the kicked-off dialog
    String deviceName = 'Unknown Device';
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        deviceName = '${a.manufacturer} ${a.model}';
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        deviceName = i.name;
      }
    } catch (_) {}

    final userDoc = _firestore.collection('users').doc(fullPhone);
    final doc = await userDoc.get();

    String finalName = state.name;
    String? publicKey;
    String? privateKey;

    if (!doc.exists) {
      if (finalName.isEmpty) finalName = 'User ${user.uid.substring(0, 4)}';
      final pair = const X25519().generateKeyPairSync();
      publicKey = pair.publicKey.toBase64();
      privateKey = pair.secretKey.toBase64();

      await userDoc.set({
        'id': user.uid,
        'name': finalName,
        'phoneNumber': fullPhone,
        'username': finalName.toLowerCase().replaceAll(' ', '_') + DateTime.now().millisecond.toString(),
        'about': 'Hey there! I am using ZuluApp.',
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
        'isOnline': true,
        'publicKey': publicKey,
        'privateKey': privateKey,
        'activeDeviceId': deviceId,
        'activeDeviceName': deviceName,
      });
    } else {
      final data = doc.data();
      if (data != null && data['name'] != null) {
        finalName = data['name'];
      }
      publicKey = data?['publicKey'];
      privateKey = data?['privateKey'];

      if (publicKey == null || privateKey == null) {
        final pair = const X25519().generateKeyPairSync();
        publicKey = pair.publicKey.toBase64();
        privateKey = pair.secretKey.toBase64();
        await userDoc.update({
          'publicKey': publicKey,
          'privateKey': privateKey,
          'lastLogin': FieldValue.serverTimestamp(),
          'isOnline': true,
          'activeDeviceId': deviceId,
          'activeDeviceName': deviceName,
        });
      } else {
        await userDoc.update({
          'lastLogin': FieldValue.serverTimestamp(),
          'isOnline': true,
          'activeDeviceId': deviceId,
          'activeDeviceName': deviceName,
        });
      }
    }

    await _storage.write(key: 'isLoggedIn', value: 'true');
    await _storage.write(key: 'phoneNumber', value: fullPhone);
    await _storage.write(key: 'name', value: finalName);
    if (privateKey != null) {
      await _storage.write(key: 'privateKey', value: privateKey);
    }
    if (publicKey != null) {
      await _storage.write(key: 'publicKey', value: publicKey);
    }

    state = state.copyWith(
      isLoading: false,
      isLoggedIn: true,
      name: finalName,
      phoneNumber: fullPhone,
    );
  }

  Future<void> logout({String? phone}) async {
    _timer?.cancel();
    // Clear activeDeviceId from Firestore so we don't falsely kick ourselves
    final p = phone ?? state.phoneNumber;
    if (p.isNotEmpty) {
      try {
        await _firestore.collection('users').doc(p).update({
          'activeDeviceId': FieldValue.delete(),
          'activeDeviceName': FieldValue.delete(),
          'isOnline': false,
        });
      } catch (_) {}
    }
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

final userProfileProvider = StreamProvider<UserModel?>((ref) {
  final authState = ref.watch(authProvider);
  if (!authState.isLoggedIn || authState.phoneNumber.isEmpty) {
    return Stream.value(null);
  }

  return FirebaseFirestore.instance
      .collection('users')
      .doc(authState.phoneNumber)
      .snapshots()
      .map((doc) {
    if (!doc.exists) return null;
    final data = doc.data()!;
    final name = data['name'] ?? data['nickname'] ?? data['displayName'] ?? authState.name;
    
    return UserModel(
      id: doc.id,
      name: name,
      username: data['username'] ?? name.toLowerCase().replaceAll(' ', '_'),
      about: data['about'] ?? data['aboutMe'] ?? 'Hey there! I am using ZuluApp.',
      phoneNumber: data['phoneNumber'] ?? data['phone'] ?? authState.phoneNumber,
      avatarUrl: data['photoUrl'] ?? data['photoURL'] ?? data['avatarUrl'],
      isOnline: data['isOnline'] == true,
      lastSeen: data['lastSeen'] is int 
          ? DateTime.fromMillisecondsSinceEpoch(data['lastSeen'])
          : (data['lastSeen'] is Timestamp 
              ? (data['lastSeen'] as Timestamp).toDate() 
              : null),
    );
  });
});
