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
    final startTime = DateTime.now();

    // 1. Essential: Load login status from secure storage
    // 2. Non-essential: Request Permissions & Fetch country code (in parallel with short timeout)
    await Future.wait([
      ref.read(authProvider.notifier).checkLoginStatus(),
      // We don't want to block splash for permissions if it takes too long
      [
        Permission.notification,
        Permission.locationWhenInUse,
      ].request().timeout(const Duration(seconds: 2), onTimeout: () => {}),
      // Fetch country code with a very short timeout for splash
      ref.read(authProvider.notifier).autoFetchCountryCode().timeout(
        const Duration(milliseconds: 1500),
      ).catchError((_) => null),
    ]);

    // 3. Ensure the splash screen is visible for at least 2 seconds total
    final elapsed = DateTime.now().difference(startTime);
    if (elapsed < const Duration(seconds: 2)) {
      await Future.delayed(const Duration(seconds: 2) - elapsed);
    }

    if (!mounted) return;

    // 4. Navigate based on persistent state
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
