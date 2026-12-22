import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import 'sign_language_screen.dart';
import 'smart_assistant_screen.dart';
import 'vision_assistant_screen.dart';

/// Screen 9: Down Syndrome World (عالم متلازمة داون) matching the reference design.
class DownSyndromeScreen extends StatelessWidget {
  const DownSyndromeScreen({super.key});

  void _showInfo(BuildContext context, String title, String desc, IconData icon, Color color) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withAlpha(32),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon, color: color, size: 34),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                desc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('رائع، لنبدأ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Responsive.constrain(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(
                child: SanadScreenHeader(
                  title: 'عالم متلازمة داون',
                  titleIcon: Icons.favorite_rounded,
                  titleIconColor: AppColors.pastelPinkAccent,
                  subtitle: 'تعلم.. تواصل.. وتنمية مهاراتك',
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  r.horizontalPadding,
                  14,
                  r.horizontalPadding,
                  16,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: r.gridColumns(phone: 2, tablet: 4),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: r.cardAspectRatio(phone: 0.96, compact: 0.88, tablet: 1.0),
                  ),
                  delegate: SliverChildListDelegate([
                    ServiceCard(
                      icon: Icons.visibility_rounded,
                      title: 'التعرف على الأشياء',
                      subtitle: 'وصف ذكي بالصوت',
                      color: AppColors.pastelPeachAccent,
                      backgroundColor: AppColors.pastelPeach,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const VisionAssistantScreen()),
                      ),
                    ),
                    ServiceCard(
                      icon: Icons.menu_book_rounded,
                      title: 'الحروف والأرقام',
                      subtitle: 'تعلم بالصور والإشارة',
                      color: AppColors.pastelYellowAccent,
                      backgroundColor: AppColors.pastelYellow,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignLanguageScreen()),
                      ),
                    ),
                    ServiceCard(
                      icon: Icons.star_rounded,
                      title: 'المساعد التعليمي',
                      subtitle: 'دروس قصيرة وممتعة',
                      color: AppColors.pastelBlueAccent,
                      backgroundColor: AppColors.pastelBlue,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SmartAssistantScreen(
                            initialPrompt: 'ساعدني في التعلم',
                          ),
                        ),
                      ),
                    ),
                    ServiceCard(
                      icon: Icons.home_work_rounded,
                      title: 'مهارات الحياة اليومية',
                      subtitle: 'خطوات الاستقلالية',
                      color: AppColors.pastelGreenAccent,
                      backgroundColor: AppColors.pastelGreen,
                      onTap: () => _showInfo(
                        context,
                        'مهارات الحياة اليومية',
                        'خطوات مصوّرة وبسيطة لتعلم المهارات اليومية مثل غسل اليدين، ترتيب الغرفة، وتنظيم الحقيبة المدرسية.',
                        Icons.home_work_rounded,
                        AppColors.pastelGreenAccent,
                      ),
                    ),
                  ]),
                ),
              ),
              // Encouraging bottom banner matching Screen 9
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.horizontalPadding,
                    6,
                    r.horizontalPadding,
                    24,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFBE4BC), Color(0xFFF7D49A)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            color: AppColors.pastelPeachAccent,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            'معاً نحقق المزيد من النجاح',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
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
