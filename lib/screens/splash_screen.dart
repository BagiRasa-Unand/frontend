import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_session.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/main_shell.dart';
import '../features/auth/presentation/login_screen.dart';

/// Splash — animated logo, wordmark and one line, then a soft fade into the app
/// (signed in) or the login screen.
/// Tap anywhere to skip the wait.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  Animation<double> _step(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin, end, curve: curve),
      );

  // Soft green disc grows behind the logo, the logo pops in with a slight
  // overshoot, then the wordmark rises and the footer fades in.
  late final Animation<double> _disc = _step(0, 0.55, Curves.easeOutCubic);
  late final Animation<double> _logoFade = _step(0.15, 0.4, Curves.easeOut);
  late final Animation<double> _logoScale = Tween<double>(
    begin: 0.6,
    end: 1,
  ).animate(_step(0.15, 0.7, Curves.easeOutBack));
  late final Animation<double> _text = _step(0.5, 0.9, Curves.easeOutCubic);
  late final Animation<Offset> _textSlide = Tween<Offset>(
    begin: const Offset(0, 0.3),
    end: Offset.zero,
  ).animate(_text);
  late final Animation<double> _footer = _step(0.7, 1, Curves.easeOut);

  Timer? _timer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), _goHome);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _goHome() async {
    if (_navigated) return;
    _navigated = true;
    // The session was restored in main() before the app started.
    final signedIn = kBypassAuth || AppSession.instance.isSignedIn;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) =>
            signedIn ? const MainShell() : const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: GestureDetector(
        onTap: _goHome,
        behavior: HitTestBehavior.opaque,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 200,
                          height: 200,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              ScaleTransition(
                                scale: _disc,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: AppColors.primarySoft,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              FadeTransition(
                                opacity: _logoFade,
                                child: ScaleTransition(
                                  scale: _logoScale,
                                  child: Image.asset(
                                    // 480px mark cut from assets/logo.png (6250px,
                                    // 5.7 MB, white wordmark), which stays the
                                    // launcher icon source.
                                    'assets/images/logo_splash.png',
                                    width: 140,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.volunteer_activism_rounded,
                                      size: 72,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        FadeTransition(
                          opacity: _text,
                          child: SlideTransition(
                            position: _textSlide,
                            child: Column(
                              children: [
                                Text.rich(
                                  const TextSpan(
                                    children: [
                                      TextSpan(text: 'Bagi'),
                                      TextSpan(
                                        text: 'Rasa',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  style: AppTextStyles.largeTitle.copyWith(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Makanan berlebih di kampus, sampai ke yang membutuhkan.',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.body.copyWith(
                                    fontSize: 15,
                                    height: 1.45,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              FadeTransition(
                opacity: _footer,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Text(
                    'SDG 2 Tanpa Kelaparan\nSDG 12 Konsumsi Bertanggung Jawab',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
