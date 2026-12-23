import 'package:flutter/material.dart';
import '../games/maak_games_home_screen.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import '../widgets/update_dialog.dart';
import 'admin_dashboard_screen.dart';
import 'autism_world_screen.dart';
import 'category_selection_screen.dart';
import 'communication_board_screen.dart';
import 'down_syndrome_screen.dart';
import 'family_support_screen.dart';
import 'profile_screen.dart';
import 'services_directory_screen.dart';
import 'settings_screen.dart';
import 'sign_language_camera_screen.dart';
import 'sign_language_screen.dart';
import 'smart_assistant_screen.dart';
import 'speech_assistant_screen.dart';
import 'vision_assistant_screen.dart';

/// Screen 4: Main Home Shell with 4-tab Bottom Navigation:
/// الرئيسية | المفضلة | الإشعارات | الملف الشخصي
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
        children: [
          _HomeContent(onOpenTab: (i) => setState(() => _currentIndex = i)),
          const _FavoritesTab(),
          const _NotificationsTab(),
          const ProfileScreen(showBack: false),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withAlpha(18),
              blurRadius: 18,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'الرئيسية',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.favorite_border_rounded),
                activeIcon: Icon(Icons.favorite_rounded),
                label: 'المفضلة',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.notifications_none_rounded),
                activeIcon: Icon(Icons.notifications_rounded),
                label: 'الإشعارات',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'الملف الشخصي',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends StatefulWidget {
  final ValueChanged<int> onOpenTab;
  const _HomeContent({required this.onOpenTab});

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _open(BuildContext context, String label, Widget screen) {
    AppState.instance.logActivity('فتح $label');
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _showQuickMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'القائمة السريعة - سند',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 14),
              SanadListTile(
                icon: Icons.family_restroom_rounded,
                iconColor: AppColors.pastelBlueAccent,
                title: 'دعم الأسرة',
                subtitle: 'نصائح ومكتبة إرشادية للأهل',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, 'دعم الأسرة', const FamilySupportScreen());
                },
              ),
              const SizedBox(height: 8),
              SanadListTile(
                icon: Icons.category_rounded,
                iconColor: AppColors.purple,
                title: 'تغيير فئة المساعدة',
                subtitle: 'تخصيص خدمات التطبيق حسب احتياجك',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, 'فئة المساعدة', const CategorySelectionScreen());
                },
              ),
              const SizedBox(height: 8),
              SanadListTile(
                icon: Icons.admin_panel_settings_rounded,
                iconColor: AppColors.accentDark,
                title: 'لوحة الإدارة',
                subtitle: 'إحصائيات وتقارير الاستخدام',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, 'لوحة الإدارة', const AdminDashboardScreen());
                },
              ),
              const SizedBox(height: 8),
              SanadListTile(
                icon: Icons.settings_rounded,
                iconColor: AppColors.primaryDark,
                title: 'الإعدادات',
                subtitle: 'إمكانية الوصول والتحديثات',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, 'الإعدادات', const SettingsScreen());
                },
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

    final primaryServices = <_HomeService>[
      _HomeService(
        title: 'لغة الإشارة',
        subtitle: 'تعلم وترجم فوراً',
        icon: Icons.sign_language_rounded,
        accent: AppColors.pastelBlueAccent,
        bg: AppColors.pastelBlue,
        onTap: () => _open(context, 'لغة الإشارة', const SignLanguageScreen()),
      ),
      _HomeService(
        title: 'عالم التوحد',
        subtitle: 'تواصل وتنظيم يومي',
        icon: Icons.extension_rounded,
        accent: AppColors.pastelPurpleAccent,
        bg: AppColors.pastelPurple,
        onTap: () => _open(context, 'عالم التوحد', const AutismWorldScreen()),
      ),
      _HomeService(
        title: 'المكفوفين وضعاف البصر',
        subtitle: 'مساعد الرؤية والصوت',
        icon: Icons.visibility_rounded,
        accent: AppColors.pastelCyanAccent,
        bg: AppColors.pastelCyan,
        onTap: () => _open(context, 'مساعد الرؤية', const VisionAssistantScreen()),
      ),
      _HomeService(
        title: 'متلازمة داون',
        subtitle: 'تعلم وتنمية مهارات',
        icon: Icons.diversity_1_rounded,
        accent: AppColors.pastelPeachAccent,
        bg: AppColors.pastelPeach,
        onTap: () => _open(context, 'متلازمة داون', const DownSyndromeScreen()),
      ),
    ];

    final extraTools = <_HomeService>[
      _HomeService(
        title: 'ألعاب معاك التعليمية',
        subtitle: '3 أقسام و9 ألعاب تفاعلية هادئة',
        icon: Icons.sports_esports_rounded,
        accent: const Color(0xFF0E4D64),
        bg: const Color(0xFFE0F2F1),
        onTap: () => _open(context, 'ألعاب معاك التعليمية', const MaakGamesHomeScreen()),
      ),
      _HomeService(
        title: 'المساعد الذكي',
        subtitle: 'اسألني وسأساعدك فوراً',
        icon: Icons.smart_toy_rounded,
        accent: AppColors.pastelBlueAccent,
        bg: AppColors.pastelBlue,
        onTap: () => _open(context, 'المساعد الذكي', const SmartAssistantScreen()),
      ),
      _HomeService(
        title: 'دليل الخدمات',
        subtitle: 'المراكز والخدمات القريبة منك',
        icon: Icons.location_on_rounded,
        accent: AppColors.primaryDark,
        bg: AppColors.backgroundSoft,
        onTap: () => _open(context, 'دليل الخدمات', const ServicesDirectoryScreen()),
      ),
      _HomeService(
        title: 'الكاميرا الذكية',
        subtitle: 'ترجمة فورية للغة الإشارة',
        icon: Icons.camera_alt_rounded,
        accent: AppColors.accentDark,
        bg: AppColors.pastelCyan,
        onTap: () => _open(context, 'الكاميرا الذكية', const SignLanguageCameraScreen()),
      ),
      _HomeService(
        title: 'دعم الأسرة',
        subtitle: 'إرشادات ومكتبة للأهل',
        icon: Icons.family_restroom_rounded,
        accent: AppColors.purple,
        bg: AppColors.pastelPurple,
        onTap: () => _open(context, 'دعم الأسرة', const FamilySupportScreen()),
      ),
      _HomeService(
        title: 'لوحة التواصل',
        subtitle: 'تواصل بالرموز والنطق',
        icon: Icons.grid_view_rounded,
        accent: AppColors.pastelGreenAccent,
        bg: AppColors.pastelGreen,
        onTap: () => _open(context, 'لوحة التواصل', const CommunicationBoardScreen()),
      ),
      _HomeService(
        title: 'مساعد النطق',
        subtitle: 'تحويل النص إلى كلام',
        icon: Icons.record_voice_over_rounded,
        accent: AppColors.pastelPeachAccent,
        bg: AppColors.pastelPeach,
        onTap: () => _open(context, 'مساعد النطق', const SpeechAssistantScreen()),
      ),
    ];

    final filteredPrimary = _query.isEmpty
        ? primaryServices
        : primaryServices
            .where((s) => s.title.contains(_query) || s.subtitle.contains(_query))
            .toList();

    final filteredExtra = _query.isEmpty
        ? extraTools
        : extraTools
            .where((s) => s.title.contains(_query) || s.subtitle.contains(_query))
            .toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Deep Navy Curved Header matching Screen 4
        SliverToBoxAdapter(
          child: Container(
            padding: EdgeInsets.fromLTRB(
              r.horizontalPadding,
              0,
              r.horizontalPadding,
              r.gap(22),
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF153257), Color(0xFF204878)],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: SafeArea(
              bottom: false,
              child: Responsive.constrain(
                child: Column(
                  children: [
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => _showQuickMenu(context),
                          icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 28),
                        ),
                        const Text(
                          'سند',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white70,
                          ),
                        ),
                        IconButton(
                          onPressed: () => widget.onOpenTab(2),
                          icon: const Icon(
                            Icons.notifications_rounded,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.gap(6)),
                    Text(
                      'أهلاً بك 👋',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: r.sp(25),
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'إزاي نقدر نساعدك النهاردة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: r.sp(13.5),
                        color: Colors.white.withAlpha(215),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: r.gap(14)),
                    // White Pill Search Bar
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _query = v.trim()),
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن خدمة...',
                        fillColor: Colors.white,
                        filled: true,
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: const BorderSide(color: AppColors.accentLight, width: 1.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Pastel 2x2 Main Category Cards
        if (filteredPrimary.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              r.horizontalPadding,
              r.gap(18),
              r.horizontalPadding,
              r.gap(14),
            ),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: r.gridColumns(phone: 2, tablet: 4),
                childAspectRatio: r.cardAspectRatio(phone: 0.96, compact: 0.88, tablet: 1.0),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final s = filteredPrimary[index];
                  return ServiceCard(
                    icon: s.icon,
                    title: s.title,
                    subtitle: s.subtitle,
                    color: s.accent,
                    backgroundColor: s.bg,
                    onTap: s.onTap,
                  );
                },
                childCount: filteredPrimary.length,
              ),
            ),
          ),

        // Quick List Tiles (المساعد الذكي / دليل الخدمات / etc.)
        if (filteredExtra.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = filteredExtra[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SanadListTile(
                      icon: item.icon,
                      iconColor: item.accent,
                      iconBg: item.bg,
                      title: item.title,
                      subtitle: item.subtitle,
                      onTap: item.onTap,
                    ),
                  );
                },
                childCount: filteredExtra.length,
              ),
            ),
          ),

        if (filteredPrimary.isEmpty && filteredExtra.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Text(
                  'لا توجد نتائج مطابقة لبحثك',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }
}

class _HomeService {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color bg;
  final VoidCallback onTap;

  _HomeService({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.bg,
    required this.onTap,
  });
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);

    return SafeArea(
      child: Responsive.constrain(
        child: AnimatedBuilder(
          animation: AppState.instance,
          builder: (context, _) {
            final favs = AppState.instance.favorites.toList();
            return Column(
              children: [
                const SanadScreenHeader(
                  title: 'المفضلة',
                  subtitle: 'وصول سريع لأكثر الخدمات استخداماً',
                  showBack: false,
                ),
                Expanded(
                  child: favs.isEmpty
                      ? const Center(
                          child: Text(
                            'لا توجد عناصر في المفضلة بعد',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.all(r.horizontalPadding),
                          itemCount: favs.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final name = favs[index];
                            return SanadListTile(
                              icon: Icons.favorite_rounded,
                              iconColor: AppColors.pastelPinkAccent,
                              iconBg: AppColors.pastelPink,
                              title: name,
                              subtitle: 'اضغط لفتح الخدمة',
                              trailing: IconButton(
                                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                                onPressed: () => AppState.instance.toggleFavorite(name),
                              ),
                              onTap: () {
                                Widget target = const SignLanguageScreen();
                                if (name.contains('المساعد')) {
                                  target = const SmartAssistantScreen();
                                } else if (name.contains('التوحد')) {
                                  target = const AutismWorldScreen();
                                } else if (name.contains('داون')) {
                                  target = const DownSyndromeScreen();
                                } else if (name.contains('دليل')) {
                                  target = const ServicesDirectoryScreen();
                                }
                                Navigator.push(context, MaterialPageRoute(builder: (_) => target));
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NotificationsTab extends StatelessWidget {
  const _NotificationsTab();

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);
    final items = const [
      (
        title: 'مرحباً بك في سند',
        body: 'يمكنك الآن استخدام الكاميرا الذكية لترجمة لغة الإشارة مباشرة.',
        time: 'الآن',
        icon: Icons.auto_awesome_rounded,
        color: AppColors.purple,
      ),
      (
        title: 'تذكير بالجدول اليومي',
        body: 'لا تنسَ متابعة الأنشطة اليومية من قسم عالم التوحد.',
        time: 'منذ ساعة',
        icon: Icons.calendar_today_rounded,
        color: AppColors.pastelGreenAccent,
      ),
      (
        title: 'مركز جديد في دليل الخدمات',
        body: 'تمت إضافة مركز التأهيل الشامل مع بيانات التواصل والتقييم.',
        time: 'أمس',
        icon: Icons.location_on_rounded,
        color: AppColors.pastelBlueAccent,
      ),
    ];

    return SafeArea(
      child: Responsive.constrain(
        child: Column(
          children: [
            const SanadScreenHeader(
              title: 'الإشعارات',
              subtitle: 'آخر التحديثات والتنبيهات من سند',
              showBack: false,
            ),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.all(r.horizontalPadding),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final n = items[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.divider.withAlpha(140)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: n.color.withAlpha(28),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(n.icon, color: n.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      n.title,
                                      style: const TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    n.time,
                                    style: const TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                n.body,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
