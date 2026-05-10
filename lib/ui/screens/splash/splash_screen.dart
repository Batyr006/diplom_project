import 'package:flutter/material.dart';

import '../../widgets/common/app_branding.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;

  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
<<<<<<< HEAD
    // Изначальное появление логотипа
=======
    // Изначальное появление
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeIn = CurvedAnimation(parent: _introCtrl, curve: Curves.easeOut);
    _scaleIn = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: Curves.easeOutBack),
    );

    // Бесконечная пульсация "дыхания"
    _pulseCtrl = AnimationController(
      vsync: this,
<<<<<<< HEAD
      duration: const Duration(milliseconds: 1800),
    );
    _pulseScale = Tween<double>(begin: 1.0, end: 1.06).animate(
=======
      duration: const Duration(milliseconds: 1500),
    );
    _pulseScale = Tween<double>(begin: 1.0, end: 1.08).animate(
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _introCtrl.forward().then((_) {
      _pulseCtrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF7B6CF6),
              Color(0xFF9B59F5),
              Color(0xFFCC44E0),
              Color(0xFFE84DAE),
              Color(0xFFEB5F8C),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.25, 0.5, 0.75, 1.0],
          ),
        ),
        child: FadeTransition(
          opacity: _fadeIn,
          child: ScaleTransition(
            scale: _scaleIn,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
<<<<<<< HEAD
                // Анимированный логотип приложения (пульсация)
                ScaleTransition(
                  scale: _pulseScale,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 30,
                          spreadRadius: 6,
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.1),
                          blurRadius: 10,
                          spreadRadius: 2,
=======
                // Анимированная иконка (пульсация)
                ScaleTransition(
                  scale: _pulseScale,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 20,
                          spreadRadius: 5,
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
<<<<<<< HEAD
                    // Настоящий логотип из assets
                    child: ClipOval(
                      child: AppBrandLogo(
                        size: 96,
                        radius: 48,
                      ),
=======
                    child: const Icon(
                      Icons.school_rounded,
                      size: 64,
                      color: Colors.white,
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
                    ),
                  ),
                ),
                const SizedBox(height: 32),
<<<<<<< HEAD
                // Название приложения
=======
                // App name
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
                Text(
                  AppBranding.appName,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                // Tagline
                const Text(
                  '✨ Учись умнее с ИИ',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
<<<<<<< HEAD
                    letterSpacing: 0.3,
=======
                    letterSpacing: 0.5,
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
                  ),
                ),
                const Spacer(),
                // Индикатор загрузки
<<<<<<< HEAD
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                    strokeWidth: 3,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                const SizedBox(height: 20),
=======
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeWidth: 3,
                ),
                const SizedBox(height: 24),
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
                const Text(
                  'Подготовка нейросетей...',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
<<<<<<< HEAD
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 52),
=======
                  ),
                ),
                const SizedBox(height: 48),
>>>>>>> 77e9eefd4fc2d141094bc34e0df77cdfdc691472
              ],
            ),
          ),
        ),
      ),
    );
  }
}
