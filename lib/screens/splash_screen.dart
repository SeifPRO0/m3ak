import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/sanad_logo.dart';
import 'welcome_screen.dart';

/// Screen 1: SANAD (سند) Splash Screen matching the uploaded design.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();

    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, _, _) => const WelcomeScreen(),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF6F7FC),
              Color(0xFFEDF2FB),
              Color(0xFFDDE7F6),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Soft bottom wave with silhouettes feel
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: CustomPaint(
                size: Size(r.width, (r.height * 0.24).clamp(130, 220)),
                painter: _BottomWavePainter(),
              ),
            ),
            // Centered family/inclusion icon silhouettes above wave
            Positioned(
              left: 0,
              right: 0,
              bottom: (r.height * 0.08).clamp(48, 86),
              child: Opacity(
                opacity: 0.85,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(Icons.accessibility_new_rounded,
                        size: r.sp(38), color: AppColors.primaryLight.withAlpha(170)),
                    SizedBox(width: r.sp(8)),
                    Icon(Icons.accessible_forward_rounded,
                        size: r.sp(46), color: AppColors.primaryDark.withAlpha(190)),
                    SizedBox(width: r.sp(8)),
                    Icon(Icons.elderly_rounded,
                        size: r.sp(40), color: AppColors.primaryLight.withAlpha(165)),
                    SizedBox(width: r.sp(6)),
                    Icon(Icons.child_care_rounded,
                        size: r.sp(30), color: AppColors.purple.withAlpha(175)),
                  ],
                ),
              ),
            ),
            // Logo content
            SafeArea(
              child: Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: r.height * 0.14),
                      child: SanadLogo(
                        size: r.isCompact ? 96 : (r.isTablet ? 132 : 116),
                        showText: true,
                        showTagline: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final backWave = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.12,
        size.width * 0.62,
        size.height * 0.38,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.54,
        size.width,
        size.height * 0.30,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      backWave,
      Paint()..color = const Color(0xFFBBD0EC).withAlpha(130),
    );

    final frontWave = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.82,
        size.width * 0.72,
        size.height * 0.54,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.42,
        size.width,
        size.height * 0.50,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      frontWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF285080), Color(0xFF17365D)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
