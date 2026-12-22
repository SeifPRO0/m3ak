import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import 'communication_board_screen.dart';
import 'smart_assistant_screen.dart';

/// Screen 8: Autism World (عالم التوحد) matching the reference design.
class AutismWorldScreen extends StatelessWidget {
  const AutismWorldScreen({super.key});

  void _showToolSheet(BuildContext context, String title, String desc, IconData icon, Color color) {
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
                  child: const Text('حسناً'),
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
                      onTap: () => _showToolSheet(
                        context,
                        'جدولي اليومي',
                        'جدول مرئي مبسط لتقسيم اليوم إلى مهام واضحة (الاستيقاظ، الإفطار، المذاكرة، اللعب، النوم) مع تذكيرات لطيفة.',
                        Icons.calendar_month_rounded,
                        AppColors.pastelGreenAccent,
                      ),
                    ),
                    ServiceCard(
                      icon: Icons.auto_stories_rounded,
                      title: 'قصص اجتماعية',
                      subtitle: 'مواقف حياتية مبسطة',
                      color: AppColors.pastelBlueAccent,
                      backgroundColor: AppColors.pastelBlue,
                      onTap: () => _showToolSheet(
                        context,
                        'قصص اجتماعية',
                        'قصص قصيرة مصوّرة تشرح المواقف اليومية مثل زيارة الطبيب، المشاركة مع الأصدقاء، والاستئذان.',
                        Icons.auto_stories_rounded,
                        AppColors.pastelBlueAccent,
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
                      onTap: () => _showToolSheet(
                        context,
                        'التعلم التفاعلي',
                        'تمارين هادئة وتفاعلية لتنمية التركيز والذاكرة والتعرف على الألوان والأشكال.',
                        Icons.sports_esports_rounded,
                        AppColors.pastelPurpleAccent,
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
