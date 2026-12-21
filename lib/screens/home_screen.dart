import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/service_card.dart';
import '../widgets/update_dialog.dart';
import 'communication_board_screen.dart';
import 'speech_assistant_screen.dart';
import 'vision_assistant_screen.dart';
import 'sign_language_screen.dart';
import 'sign_language_camera_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        checkForAppAndModelUpdates(context, silent: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          _HomeContent(),
          CommunicationBoardScreen(),
          SignLanguageScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(20),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
            BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: 'لوحة التواصل'),
            BottomNavigationBarItem(icon: Icon(Icons.sign_language), label: 'لغة الإشارة'),
            BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
          ],
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Header
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.primaryDark, AppColors.primary],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'مرحباً بك 👋',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withAlpha(204),
                                fontFamily: 'Cairo',
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'معاك يساعدك',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.white.withAlpha(76), width: 2),
                        ),
                        child: const Icon(Icons.person_rounded, color: Colors.white, size: 28),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(30),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withAlpha(25)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.tips_and_updates_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'اختر الخدمة المناسبة لك من القائمة أدناه',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withAlpha(229),
                              fontFamily: 'Cairo',
                              fontWeight: FontWeight.w500,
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
        // Section Title
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 28, 24, 16),
            child: Text(
              'الخدمات المتاحة',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFamily: 'Cairo',
              ),
            ),
          ),
        ),
        // Service Cards Grid
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.95,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
            delegate: SliverChildListDelegate([
              ServiceCard(
                icon: Icons.grid_view_rounded,
                title: 'لوحة التواصل',
                subtitle: 'تواصل بالصور والرموز',
                color: const Color(0xFF4CAF50),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunicationBoardScreen())),
              ),
              ServiceCard(
                icon: Icons.record_voice_over_rounded,
                title: 'مساعد النطق',
                subtitle: 'تحويل النص لكلام',
                color: const Color(0xFF2196F3),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SpeechAssistantScreen())),
              ),
              ServiceCard(
                icon: Icons.visibility_rounded,
                title: 'مساعد الرؤية',
                subtitle: 'وصف المحيط صوتياً',
                color: const Color(0xFFFF9800),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VisionAssistantScreen())),
              ),
              ServiceCard(
                icon: Icons.sign_language,
                title: 'لغة الإشارة',
                subtitle: 'تعلم وترجم الإشارات',
                color: const Color(0xFF9C27B0),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignLanguageScreen())),
              ),
              ServiceCard(
                icon: Icons.camera_alt_rounded,
                title: 'كاميرا الترجمة',
                subtitle: 'ترجمة فورية بالكاميرا',
                color: AppColors.accent,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignLanguageCameraScreen())),
              ),
              ServiceCard(
                icon: Icons.emergency_rounded,
                title: 'طوارئ',
                subtitle: 'اتصال سريع للطوارئ',
                color: const Color(0xFFE53935),
                onTap: () {},
              ),
            ]),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}
