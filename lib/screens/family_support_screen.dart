import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';

/// Screen 11: Family Support (دعم الأسرة) matching the reference design.
class FamilySupportScreen extends StatelessWidget {
  const FamilySupportScreen({super.key});

  void _openDetail(BuildContext context, String title, String content) {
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
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                content,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إغلاق'),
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
          child: Column(
            children: [
              const SanadScreenHeader(
                title: 'دعم الأسرة',
                titleIcon: Icons.groups_rounded,
                titleIconColor: AppColors.pastelBlueAccent,
                subtitle: 'موارد وإرشادات لمساعدة أسرتك',
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.all(r.horizontalPadding),
                  children: [
                    SanadListTile(
                      icon: Icons.favorite_rounded,
                      iconColor: AppColors.pastelPeachAccent,
                      iconBg: AppColors.pastelPeach,
                      title: 'نصائح للتعامل مع طفلك',
                      subtitle: 'إرشادات عملية للتواصل الإيجابي',
                      onTap: () => _openDetail(
                        context,
                        'نصائح للتعامل مع طفلك',
                        'حافظ على الهدوء والصبر، استخدم جملاً قصيرة وواضحة، وعزّز السلوكيات الإيجابية بالمدح والمكافآت الصغيرة.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SanadListTile(
                      icon: Icons.event_available_rounded,
                      iconColor: AppColors.pastelGreenAccent,
                      iconBg: AppColors.pastelGreen,
                      title: 'متابعة الأنشطة اليومية',
                      subtitle: 'سجل التقدم والإنجازات اليومية',
                      onTap: () => _openDetail(
                        context,
                        'متابعة الأنشطة اليومية',
                        'يمكنك تقسيم الأنشطة إلى خطوات صغيرة ومتابعة إنجازها يومياً لمساعدة طفلك على الشعور بالإنجاز والاستقلالية.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SanadListTile(
                      icon: Icons.menu_book_rounded,
                      iconColor: AppColors.pastelPurpleAccent,
                      iconBg: AppColors.pastelPurple,
                      title: 'مكتبة إرشادية',
                      subtitle: 'مقالات وأدلة موثوقة للوالدين',
                      onTap: () => _openDetail(
                        context,
                        'مكتبة إرشادية',
                        'تضم المكتبة أدلة مبسطة حول التعامل مع التوحد، متلازمة داون، وضعف السمع والبصر لدعم الأسرة في كل مرحلة.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SanadListTile(
                      icon: Icons.support_agent_rounded,
                      iconColor: AppColors.pastelBlueAccent,
                      iconBg: AppColors.pastelBlue,
                      title: 'تواصل مع المختصين',
                      subtitle: 'استشارات وتوجيه من خبراء معتمدين',
                      onTap: () => _openDetail(
                        context,
                        'تواصل مع المختصين',
                        'تواصل مع أقرب مركز تأهيل عبر دليل الخدمات لحجز جلسة استشارية مع أخصائي نطق أو تربية خاصة.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
