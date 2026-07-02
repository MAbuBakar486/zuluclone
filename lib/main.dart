import 'package:firebase_core/firebase_core.dart';
import 'router.dart';
import 'app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'services/localization_service.dart';
import 'viewmodels/theme_viewmodel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(

  );

  // Load localization assets first
  final localizationService = await LocalizationService.load();

  runApp(
    ProviderScope(
      overrides: [
        localizationProvider.overrideWithValue(localizationService),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp.router(
      title: Appname,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      // Light Mode Color Mapping
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        primaryColor: zuluappPRIMARYcolor,
        scaffoldBackgroundColor: zuluappBACKGROUNDcolorLightMode,
        dialogBackgroundColor: zuluappDIALOGColorLightMode,
        colorScheme: ColorScheme.light(
          primary: zuluappPRIMARYcolor,
          secondary: zuluappSECONDARYolor,
          background: zuluappBACKGROUNDcolorLightMode,
          surface: zuluappCONTAINERboxColorLightMode,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: zuluappAPPBARcolorLightMode,
          elevation: 0,
        ),
      ),
      // Dark Mode Color Mapping
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: zuluappPRIMARYcolor,
        scaffoldBackgroundColor: zuluappBACKGROUNDcolorDarkMode,
        dialogBackgroundColor: zuluappDIALOGColorDarkMode,
        colorScheme: ColorScheme.dark(
          primary: zuluappPRIMARYcolor,
          secondary: zuluappSECONDARYolor,
          background: zuluappBACKGROUNDcolorDarkMode,
          surface: zuluappCONTAINERboxColorDarkMode,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: zuluappAPPBARcolorDarkMode,
          elevation: 0,
        ),
      ),
      routerConfig: appRouter,
    );
  }
}
