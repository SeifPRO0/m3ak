import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _highContrast = false;
  bool _largeText = false;
  bool _vibration = true;
  bool _soundEffects = true;
  double _speechRate = 0.5;
  bool _checkingUpdates = false;

  Future<void> _handleCheckForUpdates() async {
    if (_checkingUpdates) return;
    setState(() => _checkingUpdates = true);
    try {
      await checkForAppAndModelUpdates(context, silent: false);
    } finally {
      if (mounted) {
        setState(() => _checkingUpdates = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        backgroundColor: AppColors.primaryDark,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withAlpha(76), width: 2),
                  ),
                  child: const Icon(Icons.person_rounded, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 16),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('المستخدم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white, fontFamily: 'Cairo')),
                    SizedBox(height: 2),
                    Text('تعديل الملف الشخصي', style: TextStyle(fontSize: 13, color: Colors.white70, fontFamily: 'Cairo')),
                  ],
                ),
                const Spacer(),
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.edit_rounded, color: Colors.white, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Accessibility section
          const _SectionTitle(title: 'إمكانية الوصول', icon: Icons.accessibility_new_rounded),
          const SizedBox(height: 12),
          _SettingsTile(
            icon: Icons.contrast_rounded,
            title: 'تباين عالي',
            subtitle: 'ألوان أوضح للرؤية الضعيفة',
            trailing: Switch(
              value: _highContrast,
              onChanged: (v) => setState(() => _highContrast = v),
              activeThumbColor: AppColors.accent,
            ),
          ),
          _SettingsTile(
            icon: Icons.text_increase_rounded,
            title: 'نص كبير',
            subtitle: 'تكبير حجم الخطوط',
            trailing: Switch(
              value: _largeText,
              onChanged: (v) => setState(() => _largeText = v),
              activeThumbColor: AppColors.accent,
            ),
          ),
          const SizedBox(height: 20),

          // Speech section
          const _SectionTitle(title: 'النطق والصوت', icon: Icons.record_voice_over_rounded),
          const SizedBox(height: 12),
          _SettingsTile(
            icon: Icons.speed_rounded,
            title: 'سرعة النطق',
            subtitle: 'تحكم في سرعة الكلام',
            trailing: SizedBox(
              width: 140,
              child: Slider(
                value: _speechRate,
                onChanged: (v) => setState(() => _speechRate = v),
                activeColor: AppColors.accent,
              ),
            ),
          ),
          _SettingsTile(
            icon: Icons.vibration_rounded,
            title: 'الاهتزاز',
            subtitle: 'اهتزاز عند الإشعارات',
            trailing: Switch(
              value: _vibration,
              onChanged: (v) => setState(() => _vibration = v),
              activeThumbColor: AppColors.accent,
            ),
          ),
          _SettingsTile(
            icon: Icons.music_note_rounded,
            title: 'المؤثرات الصوتية',
            subtitle: 'أصوات عند الضغط',
            trailing: Switch(
              value: _soundEffects,
              onChanged: (v) => setState(() => _soundEffects = v),
              activeThumbColor: AppColors.accent,
            ),
          ),
          const SizedBox(height: 20),

          // General section
          const _SectionTitle(title: 'عام', icon: Icons.settings_rounded),
          const SizedBox(height: 12),
          _SettingsTile(
            icon: Icons.language_rounded,
            title: 'اللغة',
            subtitle: 'العربية',
            trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textSecondary),
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.info_outline_rounded,
            title: 'عن التطبيق',
            subtitle: 'الإصدار 1.0.0',
            trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textSecondary),
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.help_outline_rounded,
            title: 'المساعدة والدعم',
            subtitle: 'تواصل معنا',
            trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textSecondary),
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.system_update_rounded,
            title: 'التحقق من التحديثات',
            subtitle: 'البحث عن تحديثات التطبيق والنموذج',
            trailing: _checkingUpdates
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textSecondary),
            onTap: _checkingUpdates ? null : _handleCheckForUpdates,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.accent, size: 20),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary, fontFamily: 'Cairo')),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 42, height: 42,
          decoration: BoxDecoration(color: AppColors.accent.withAlpha(20), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: AppColors.accent, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600, fontSize: 15)),
        subtitle: Text(subtitle, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: AppColors.textSecondary)),
        trailing: trailing,
      ),
    );
  }
}
