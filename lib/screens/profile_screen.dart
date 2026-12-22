import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import 'admin_dashboard_screen.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

/// Screen 13: My Profile (ملفي الشخصي) matching the reference design.
class ProfileScreen extends StatelessWidget {
  final bool showBack;
  const ProfileScreen({super.key, this.showBack = true});

  void _editName(BuildContext context) {
    final controller = TextEditingController(text: AppState.instance.userName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'تعديل الاسم',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'أدخل اسمك'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'Cairo')),
          ),
          ElevatedButton(
            onPressed: () {
              AppState.instance.setUserProfile(name: controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('حفظ', style: TextStyle(fontFamily: 'Cairo')),
          ),
        ],
      ),
    );
  }

  void _showActivitySheet(BuildContext context) {
    final items = AppState.instance.recentActivity;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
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
              const SizedBox(height: 14),
              const Text(
                'سجل الأنشطة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 12),
              ...items.take(5).map(
                    (a) => ListTile(
                      leading: const Icon(Icons.history_rounded, color: AppColors.pastelBlueAccent),
                      title: Text(a, style: const TextStyle(fontFamily: 'Cairo', fontSize: 14)),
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
          child: AnimatedBuilder(
            animation: AppState.instance,
            builder: (context, _) {
              final state = AppState.instance;
              return ListView(
                padding: EdgeInsets.only(bottom: r.gap(24)),
                children: [
                  SanadScreenHeader(
                    title: 'ملفي الشخصي',
                    showBack: showBack,
                  ),
                  SizedBox(height: r.gap(12)),
                  // Avatar + Edit button
                  Center(
                    child: Stack(
                      alignment: Alignment.bottomLeft,
                      children: [
                        Container(
                          width: r.sp(102),
                          height: r.sp(102),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.pastelPurple, AppColors.pastelBlue],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryDark.withAlpha(24),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            size: r.sp(54),
                            color: AppColors.primaryDark,
                          ),
                        ),
                        Material(
                          color: AppColors.primaryDark,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _editName(context),
                            child: const Padding(
                              padding: EdgeInsets.all(7),
                              child: Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.userName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: r.sp(20),
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  if (state.userEmail.isNotEmpty)
                    Text(
                      state.userEmail,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  SizedBox(height: r.gap(20)),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
                    child: Column(
                      children: [
                        SanadListTile(
                          icon: Icons.person_outline_rounded,
                          iconColor: AppColors.pastelBlueAccent,
                          iconBg: AppColors.pastelBlue,
                          title: 'بيانات الحساب',
                          onTap: () => _editName(context),
                        ),
                        const SizedBox(height: 10),
                        SanadListTile(
                          icon: Icons.settings_accessibility_rounded,
                          iconColor: AppColors.pastelPurpleAccent,
                          iconBg: AppColors.pastelPurple,
                          title: 'إعدادات الوصول',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SettingsScreen()),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SanadListTile(
                          icon: Icons.favorite_rounded,
                          iconColor: AppColors.pastelPinkAccent,
                          iconBg: AppColors.pastelPink,
                          title: 'المفضلة',
                          subtitle: '${state.favorites.length} عناصر محفوظة',
                          onTap: () {},
                        ),
                        const SizedBox(height: 10),
                        SanadListTile(
                          icon: Icons.history_rounded,
                          iconColor: AppColors.pastelGreenAccent,
                          iconBg: AppColors.pastelGreen,
                          title: 'سجل الأنشطة',
                          onTap: () => _showActivitySheet(context),
                        ),
                        const SizedBox(height: 10),
                        SanadListTile(
                          icon: Icons.dashboard_rounded,
                          iconColor: AppColors.accentDark,
                          iconBg: AppColors.pastelCyan,
                          title: 'لوحة الإدارة',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (_) => const LoginScreen()),
                              (_) => false,
                            );
                          },
                          icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                          label: const Text(
                            'تسجيل الخروج',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
