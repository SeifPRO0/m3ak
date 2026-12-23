import 'package:flutter/material.dart';
import '../games/play/social_stories_game.dart';
import '../games/play/visual_schedule_game.dart';
import '../games/sections/autism_games_section.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import 'communication_board_screen.dart';
import 'smart_assistant_screen.dart';

/// Screen 8: Autism World (عالم التوحد) matching the reference design.
class AutismWorldScreen extends StatelessWidget {
  const AutismWorldScreen({super.key});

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
                  title: 'عالم التوحد',
                  titleIcon: Icons.extension_rounded,
                  titleIconColor: AppColors.pastelBlueAccent,
                  subtitle: 'مجموعة أدوات ذكية لدعم التواصل\nوتنظيم الحياة اليومية',
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.horizontalPadding,
                    8,
                    r.horizontalPadding,
                    16,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.pastelBlue, AppColors.pastelPurple],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white, width: 1.6),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.child_friendly_rounded,
                            color: AppColors.pastelBlueAccent,
                            size: 34,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'رحلة يومية هادئة وممتعة',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'خطط يومك بسهولة باستخدام الصور والجداول المرئية.',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.35,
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
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: r.gridColumns(phone: 2, tablet: 4),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: r.cardAspectRatio(phone: 0.96, compact: 0.88, tablet: 1.0),
                  ),
                  delegate: SliverChildListDelegate([
                    ServiceCard(
                      icon: Icons.calendar_month_rounded,
                      title: 'جدولي اليومي',
                      subtitle: 'تنظيم الروتين بالصور',
                      color: AppColors.pastelGreenAccent,
                      backgroundColor: AppColors.pastelGreen,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const VisualScheduleGame(),
                        ),
                      ),
                    ),
                    ServiceCard(
                      icon: Icons.auto_stories_rounded,
                      title: 'قصص اجتماعية',
                      subtitle: 'مواقف حياتية مبسطة',
                      color: AppColors.pastelBlueAccent,
                      backgroundColor: AppColors.pastelBlue,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SocialStoriesGame(),
                        ),
                      ),
                    ),
                    ServiceCard(
                      icon: Icons.sentiment_satisfied_alt_rounded,
                      title: 'مشاعري واحتياجاتي',
                      subtitle: 'لوحة التواصل الذكية',
                      color: AppColors.pastelYellowAccent,
                      backgroundColor: AppColors.pastelYellow,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CommunicationBoardScreen(),
                        ),
                      ),
                    ),
                    ServiceCard(
                      icon: Icons.sports_esports_rounded,
                      title: 'التعلم التفاعلي',
                      subtitle: 'أنشطة وألعاب تعليمية',
                      color: AppColors.pastelPurpleAccent,
                      backgroundColor: AppColors.pastelPurple,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AutismGamesSection(),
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
                    16,
                    r.horizontalPadding,
                    24,
                  ),
                  child: SanadListTile(
                    icon: Icons.smart_toy_rounded,
                    iconColor: AppColors.pastelBlueAccent,
                    iconBg: AppColors.pastelBlue,
                    title: 'المساعد الذكي للتوحد',
                    subtitle: 'احصل على جدول يومي أو نصائح مخصصة',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SmartAssistantScreen(
                          initialPrompt: 'أريد جدولاً يومياً',
                        ),
                      ),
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
