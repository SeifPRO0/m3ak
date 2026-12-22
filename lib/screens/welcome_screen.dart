import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import 'home_screen.dart';
import 'login_screen.dart';

/// Screen 2: Onboarding / Welcome Screen for SANAD (سند).
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      title: 'مرحباً بك في سند',
      subtitle: 'تطبيق ذكي لمساعدة الأشخاص\nذوي الإعاقة وأسرهم',
      primaryColor: AppColors.pastelBlue,
      accentColor: AppColors.primaryDark,
      icons: [
        Icons.accessible_forward_rounded,
        Icons.volunteer_activism_rounded,
        Icons.diversity_3_rounded,
      ],
    ),
    _OnboardingSlide(
      title: 'تواصل بلا حواجز',
      subtitle: 'ترجمة فورية للغة الإشارة، لوحة تواصل\nذكية، ومساعد صوتي متكامل',
      primaryColor: AppColors.pastelPurple,
      accentColor: AppColors.purple,
      icons: [
        Icons.sign_language_rounded,
        Icons.camera_alt_rounded,
        Icons.record_voice_over_rounded,
      ],
    ),
    _OnboardingSlide(
      title: 'دعم شامل لك ولأسرتك',
      subtitle: 'أدوات لعالم التوحد ومتلازمة داون،\nودليل لأقرب المراكز والخدمات',
      primaryColor: AppColors.pastelCyan,
      accentColor: AppColors.accentDark,
      icons: [
        Icons.extension_rounded,
        Icons.psychology_rounded,
        Icons.location_on_rounded,
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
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
            colors: [Color(0xFFF6F7FC), Color(0xFFECEFF9)],
          ),
        ),
        child: SafeArea(
          child: Responsive.constrain(
            child: Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) => setState(() => _page = index),
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.horizontalPadding + 8,
                          vertical: r.gap(20),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(height: r.gap(26)),
                            Text(
                              slide.title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: r.sp(26),
                                fontWeight: FontWeight.w900,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            SizedBox(height: r.gap(10)),
                            Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: r.sp(15),
                                color: AppColors.textSecondary,
                                height: 1.55,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: r.gap(32)),
                            // Warm inclusive illustration card
                            Container(
                              width: double.infinity,
                              constraints: BoxConstraints(
                                maxHeight: (r.height * 0.36).clamp(180, 300),
                                minHeight: 165,
                              ),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: slide.primaryColor,
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: slide.accentColor.withAlpha(24),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _FloatingHeart(color: AppColors.pastelPinkAccent, size: r.sp(18)),
                                      SizedBox(width: r.sp(28)),
                                      _FloatingHeart(color: AppColors.pastelBlueAccent, size: r.sp(14)),
                                    ],
                                  ),
                                  SizedBox(height: r.gap(12)),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: r.sp(14),
                                    runSpacing: r.sp(10),
                                    children: slide.icons.asMap().entries.map((entry) {
                                      final isMiddle = entry.key == 1;
                                      return Container(
                                        width: isMiddle ? r.sp(82) : r.sp(64),
                                        height: isMiddle ? r.sp(82) : r.sp(64),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: slide.accentColor.withAlpha(30),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          entry.value,
                                          size: isMiddle ? r.sp(42) : r.sp(32),
                                          color: slide.accentColor,
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Dots + Buttons
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.horizontalPadding + 10,
                    8,
                    r.horizontalPadding + 10,
                    r.gap(20),
                  ),
                  child: Column(
                    children: [
                      // Pagination Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (i) {
                          final active = i == _page;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 22 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primaryDark
                                  : AppColors.primaryDark.withAlpha(55),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          );
                        }),
                      ),
                      SizedBox(height: r.gap(20)),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _next,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: Text(
                            _page == _slides.length - 1 ? 'ابدأ الآن' : 'التالي',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const HomeScreen()),
                          );
                        },
                        child: const Text(
                          'تخطي',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingHeart extends StatelessWidget {
  final Color color;
  final double size;
  const _FloatingHeart({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.favorite_rounded, color: color.withAlpha(180), size: size);
  }
}

class _OnboardingSlide {
  final String title;
  final String subtitle;
  final Color primaryColor;
  final Color accentColor;
  final List<IconData> icons;

  const _OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.primaryColor,
    required this.accentColor,
    required this.icons,
  });
}
