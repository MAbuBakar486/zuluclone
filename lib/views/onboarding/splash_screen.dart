import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../app_constants.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../services/localization_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    // 1. Request Notification and Location Permissions
    try {
      await [
        Permission.notification,
        Permission.locationWhenInUse,
      ].request();
    } catch (e) {
      // Graceful fallback
    }

    // 2. Load login status from secure storage
    await ref.read(authProvider.notifier).checkLoginStatus();

    // 3. Fetch country code based on location (with a timeout so splash doesn't hang)
    await ref.read(authProvider.notifier).autoFetchCountryCode().timeout(
      const Duration(seconds: 6),
      onTimeout: () => print('Country auto-detection timed out at Splash'),
    ).catchError((_) => null);

    // 4. Wait for brand animation/display
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    // 5. Navigate based on persistent state
    final isLoggedIn = ref.read(authProvider).isLoggedIn;
    if (isLoggedIn) {
      context.go('/home');
    } else {
      context.go('/phone');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    isDark ? AppLogoPathDarkModeLogo : AppLogoPathLightModeLogo,
                    width: 110,
                    height: 110,
                    errorBuilder: (context, error, stackTrace) => CircleAvatar(
                      radius: 50,
                      backgroundColor: zuluappPRIMARYcolor,
                      child: Text(
                        Appname.substring(0, 1),
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: zuluappWhite,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  Appname,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                    color: isDark ? zuluappWhite : zuluappPRIMARYcolor,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Column(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(zuluappSECONDARYolor),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '${localization.translate('welcometo')}$Appname',
                  style: TextStyle(
                    fontSize: 14,
                    color: zuluappGrey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
