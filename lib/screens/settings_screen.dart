import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import '../widgets/update_dialog.dart';

/// Screen 14: Settings (الإعدادات) matching the reference design,
/// wired to global AppState accessibility toggles and update checker.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checkingUpdates = false;
  String _appVersion = '...';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        final formatted = info.buildNumber.isNotEmpty
            ? '${info.version} (${info.buildNumber})'
            : info.version;
        setState(() => _appVersion = formatted);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _appVersion = '');
      }
    }
  }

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
                padding: EdgeInsets.only(bottom: r.gap(28)),
                children: [
                  const SanadScreenHeader(title: 'الإعدادات'),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionLabel('إعدادات الوصول'),
                        const SizedBox(height: 8),
                        _GroupCard(
                          children: [
                            _ToggleRow(
                              icon: Icons.text_fields_rounded,
                              title: 'تكبير حجم الخط',
                              value: state.largeText,
                              onChanged: state.setLargeText,
                            ),
                            const _RowDivider(),
                            _ToggleRow(
                              icon: Icons.contrast_rounded,
                              title: 'الوضع عالي التباين',
                              value: state.highContrast,
                              onChanged: state.setHighContrast,
                            ),
                            const _RowDivider(),
                            _ToggleRow(
                              icon: Icons.volume_up_rounded,
                              title: 'تشغيل الصوت تلقائياً',
                              value: state.autoSpeak,
                              onChanged: state.setAutoSpeak,
                            ),
                            const _RowDivider(),
                            _NavRow(
                              icon: Icons.language_rounded,
                              title: 'لغة التطبيق',
                              valueText: 'العربية',
                              onTap: () {},
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const _SectionLabel('إعدادات عامة'),
                        const SizedBox(height: 8),
                        _GroupCard(
                          children: [
                            _ToggleRow(
                              icon: Icons.notifications_none_rounded,
                              title: 'الإشعارات',
                              value: state.notificationsEnabled,
                              onChanged: state.setNotificationsEnabled,
                            ),
                            const _RowDivider(),
                            _NavRow(
                              icon: Icons.shield_outlined,
                              title: 'الخصوصية والأمان',
                              onTap: () {},
                            ),
                            const _RowDivider(),
                            _NavRow(
                              icon: Icons.system_update_rounded,
                              title: 'التحقق من التحديثات',
                              trailing: _checkingUpdates
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : null,
                              onTap: _checkingUpdates ? () {} : _handleCheckForUpdates,
                            ),
                            const _RowDivider(),
                            _NavRow(
                              icon: Icons.info_outline_rounded,
                              title: 'عن تطبيق سند',
                              valueText: _appVersion,
                              onTap: () {},
                            ),
                          ],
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final List<Widget> children;
  const _GroupCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider.withAlpha(140)),
      ),
      child: Column(children: children),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 56,
      endIndent: 16,
      color: AppColors.divider.withAlpha(130),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeThumbColor: Colors.white,
      activeTrackColor: AppColors.accent,
      secondary: Icon(icon, color: AppColors.primaryDark, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    );
  }
}

class _NavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? valueText;
  final Widget? trailing;
  final VoidCallback onTap;

  const _NavRow({
    required this.icon,
    required this.title,
    this.valueText,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.primaryDark, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
      trailing: trailing ??
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (valueText != null) ...[
                Text(
                  valueText!,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              const Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: AppColors.textMuted),
            ],
          ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    );
  }
}
