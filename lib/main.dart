import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/utils/language_provider.dart';
import 'package:salinkamay/utils/voice_provider.dart';
import 'package:salinkamay/screens/camera_translator_screen.dart';
import 'package:salinkamay/screens/dataset_collector_screen.dart';
import 'package:salinkamay/screens/splash_screen.dart';
import 'package:salinkamay/screens/home_screen.dart';
import 'package:salinkamay/screens/text_to_fsl_screen.dart';
import 'package:salinkamay/screens/settings_screen.dart';
import 'package:salinkamay/controllers/timer_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:salinkamay/screens/dataset_manager_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? false;
  final isTagalog = prefs.getBool('isTagalog') ?? false; // English on first open
  final ttsMale = prefs.getBool('ttsMale') ?? true;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(isDarkMode: isDarkMode)),
        ChangeNotifierProvider(create: (_) => TimerController()),
        ChangeNotifierProvider(create: (_) => LanguageProvider(isTagalog: isTagalog)),
        ChangeNotifierProvider(create: (_) => VoiceProvider(isMale: ttsMale)),
      ],
      child: const SalinkamayApp(),
    ),
  );
}

class SalinkamayApp extends StatelessWidget {
  const SalinkamayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SALINKAMAY',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          // Cap the phone's font size setting so big system fonts don't break the layout
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.15)),
              child: child!,
            );
          },
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/home': (context) => const HomeScreen(),
            '/text_to_fsl': (context) => const TextToFslScreen(),
            '/settings': (context) => const SettingsScreen(),
            '/camera_translator': (context) => const CameraTranslatorScreen(),
            '/dataset_collector': (context) => const DatasetCollectorScreen(),
            '/dataset_manager': (context) => const DatasetManagerScreen(),
          },
        );
      },
    );
  }
}
