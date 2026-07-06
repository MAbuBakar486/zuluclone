import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:zulucne/services/chat_database_service.dart';
import 'models/isar_models.dart';
import 'router.dart';
import 'app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'services/localization_service.dart';
import 'services/notification_service.dart';
import 'viewmodels/theme_viewmodel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  await FirebaseAppCheck.instance.activate(
    providerAndroid: AndroidPlayIntegrityProvider(),
    providerApple: AppleDeviceCheckProvider(),
  );

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize Isar
  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [IsarChatSchema, IsarMessageSchema],
    directory: dir.path,
  );

  // Load localization assets first
  final localizationService = await LocalizationService.load();
  
  final container = ProviderContainer(
    overrides: [
      localizationProvider.overrideWithValue(localizationService),
      isarProvider.overrideWithValue(isar),
    ],
  );

  // Initialize notifications
  await container.read(notificationServiceProvider).initialize();

  runApp(
    UncontrolledProviderScope(
      container: container,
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
        dialogTheme: DialogThemeData(backgroundColor: zuluappDIALOGColorLightMode),
        colorScheme: ColorScheme.light(
          primary: zuluappPRIMARYcolor,
          secondary: zuluappSECONDARYolor,
          surface: zuluappBACKGROUNDcolorLightMode,
          surfaceContainerHighest: zuluappCONTAINERboxColorLightMode,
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
        dialogTheme: DialogThemeData(backgroundColor: zuluappDIALOGColorDarkMode),
        colorScheme: ColorScheme.dark(
          primary: zuluappPRIMARYcolor,
          secondary: zuluappSECONDARYolor,
          surface: zuluappBACKGROUNDcolorDarkMode,
          surfaceContainerHighest: zuluappCONTAINERboxColorDarkMode,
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
