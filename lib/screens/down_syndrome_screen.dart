import 'package:flutter/material.dart';
import '../games/play/daily_life_skills_game.dart';
import '../games/sections/down_syndrome_games_section.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import 'sign_language_screen.dart';
import 'smart_assistant_screen.dart';
import 'vision_assistant_screen.dart';

/// Screen 9: Down Syndrome World (عالم متلازمة داون) matching the reference design.
class DownSyndromeScreen extends StatelessWidget {
  const DownSyndromeScreen({super.key});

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
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DailyLifeSkillsGame(),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.horizontalPadding,
                    6,
                    r.horizontalPadding,
                    12,
                  ),
                  child: SanadListTile(
                    icon: Icons.sports_esports_rounded,
                    iconColor: const Color(0xFF0E4D64),
                    iconBg: const Color(0xFFE0F2F1),
                    title: 'ألعاب متلازمة داون التفاعلية',
                    subtitle: 'الأشكال والألوان، الحروف الناطقة، والمهارات اليومية',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DownSyndromeGamesSection(),
                      ),
                    ),
                  ),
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
