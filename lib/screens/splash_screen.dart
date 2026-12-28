import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/screens/guide_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Drives the pulsing rings and the floating logo.
  late final AnimationController _fx = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _fx.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  _navigateToHome() async {
    await Future.delayed(const Duration(seconds: 3));
    final prefs = await SharedPreferences.getInstance();
    final guideSeen = prefs.getBool(guideSeenKey) ?? false;
    if (!mounted) return;
    if (guideSeen) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const GuideScreen(firstRun: true)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryBlue,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryBlue, Color(0xFF1D4ED8), AppTheme.accentBlue],
          ),
        ),
        child: Stack(
          children: [
            // Soft background circles
            Positioned(top: -80, right: -60, child: _circle(220)),
            Positioned(bottom: -100, left: -70, child: _circle(260)),

            // Logo, name and tagline
            // (shrinks on small or landscape screens and stays above the loading text)
            Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16,
                  MediaQuery.sizeOf(context).height < 480 ? 140 : 16),
              child: Center(
              child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 300,
                    height: 300,
                    child: AnimatedBuilder(
                      animation: _fx,
                      builder: (context, child) {
                        final float = math.sin(_fx.value * 2 * math.pi) * 6;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Three rings that expand and fade, one after another.
                            for (var i = 0; i < 3; i++)
                              Builder(builder: (_) {
                                final t = (_fx.value + i / 3) % 1.0;
                                return Container(
                                  width: 160 + 140 * t,
                                  height: 160 + 140 * t,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white
                                          .withValues(alpha: 0.35 * (1 - t)),
                                      width: 2,
                                    ),
                                  ),
                                );
                              }),
                            Transform.translate(
                                offset: Offset(0, float), child: child),
                          ],
                        );
                      },
                      child: ZoomIn(
                        duration: const Duration(milliseconds: 900),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(40),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.25),
                                blurRadius: 40,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Image.asset('assets/images/logo2.png',
                              width: 160, height: 160),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeInUp(
                    delay: const Duration(milliseconds: 500),
                    duration: const Duration(milliseconds: 700),
                    child: const Text(
                      'SALINKAMAY',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeInUp(
                    delay: const Duration(milliseconds: 800),
                    duration: const Duration(milliseconds: 700),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'AI Filipino Sign Language Translator',
                        style: TextStyle(fontSize: 13, color: Colors.white, letterSpacing: 0.5),
                      ),
                    ),
                  ),
                ],
              ),
              ),
              ),
            ),

            // Loading indicator and school name
            Positioned(
              left: 0,
              right: 0,
              bottom: 48,
              child: FadeIn(
                delay: const Duration(milliseconds: 1100),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Southern Luzon State University – Gumaca',
                      style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Version 1.0',
                      style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.07),
      ),
    );
  }
}
