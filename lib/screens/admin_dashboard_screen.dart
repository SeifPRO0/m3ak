import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';

/// Screen 15: Admin Dashboard (لوحة الإدارة) matching the reference design.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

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
                  title: 'لوحة الإدارة',
                  titleIcon: Icons.shield_rounded,
                  titleIconColor: AppColors.primaryDark,
                ),
              ),
              // Top KPI Cards
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.horizontalPadding,
                    10,
                    r.horizontalPadding,
                    18,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.groups_rounded,
                          iconColor: AppColors.pastelBlueAccent,
                          value: '98%',
                          label: 'معدل الرضا',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.star_rounded,
                          iconColor: AppColors.pastelYellowAccent,
                          value: '12.5K',
                          label: 'عدد المستخدمين',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
                  child: const Text(
                    'إدارة المحتوى',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.all(r.horizontalPadding),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: r.gridColumns(phone: 2, tablet: 4),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: r.cardAspectRatio(phone: 1.05, compact: 0.96, tablet: 1.05),
                  ),
                  delegate: SliverChildListDelegate([
                    ServiceCard(
                      icon: Icons.add_box_rounded,
                      title: 'إضافة محتوى',
                      subtitle: 'دروس ومقالات جديدة',
                      color: AppColors.pastelGreenAccent,
                      backgroundColor: Colors.white,
                      onTap: () {},
                    ),
                    ServiceCard(
                      icon: Icons.warning_amber_rounded,
                      title: 'مراجعة البلاغات',
                      subtitle: '3 بلاغات قيد المراجعة',
                      color: AppColors.pastelPeachAccent,
                      backgroundColor: Colors.white,
                      onTap: () {},
                    ),
                    ServiceCard(
                      icon: Icons.manage_accounts_rounded,
                      title: 'إدارة المستخدمين',
                      subtitle: 'الصلاحيات والحسابات',
                      color: AppColors.pastelPurpleAccent,
                      backgroundColor: Colors.white,
                      onTap: () {},
                    ),
                    ServiceCard(
                      icon: Icons.bar_chart_rounded,
                      title: 'تقارير الاستخدام',
                      subtitle: 'ملخص الأداء الشهري',
                      color: AppColors.pastelBlueAccent,
                      backgroundColor: Colors.white,
                      onTap: () {},
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider.withAlpha(140)),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 32),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.primaryDark,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
