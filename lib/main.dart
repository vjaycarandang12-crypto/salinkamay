import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/screens/splash_screen.dart';
import 'package:salinkamay/screens/home_screen.dart';
import 'package:salinkamay/screens/camera_screen.dart';
import 'package:salinkamay/screens/text_to_fsl_screen.dart';
import 'package:salinkamay/screens/settings_screen.dart';
import 'package:salinkamay/controllers/timer_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => TimerController()),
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
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/home': (context) => const HomeScreen(),
            '/camera': (context) => const CameraScreen(),
            '/text_to_fsl': (context) => const TextToFslScreen(),
            '/settings': (context) => const SettingsScreen(),
          },
        );
      },
    );
  }
}
