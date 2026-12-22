import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import 'sign_language_camera_screen.dart';

/// Screen 6: Sign Language (لغة الإشارة) matching the reference design
/// while preserving all 31 Arabic sign language letter images and camera translator.
class SignLanguageScreen extends StatefulWidget {
  const SignLanguageScreen({super.key});

  @override
  State<SignLanguageScreen> createState() => _SignLanguageScreenState();
}

class _SignLanguageScreenState extends State<SignLanguageScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const List<String> letters = [
    "أ", "ب", "ت", "ث", "ج", "ح", "خ", "د", "ذ", "ر",
    "ز", "س", "ش", "ص", "ض", "ط", "ظ", "ع", "غ", "ف",
    "ق", "ك", "ل", "م", "ن", "هـ", "و", "ي", "ة", "ال", "لا"
  ];

  String _searchQuery = "";

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive(context);
    final filtered = letters
        .asMap()
        .entries
        .where((e) => _searchQuery.isEmpty || e.value.contains(_searchQuery))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Responsive.constrain(
          child: Column(
            children: [
              const SanadScreenHeader(title: 'لغة الإشارة'),
              Expanded(
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // Featured learning hero card matching Screen 6
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          r.horizontalPadding,
                          6,
                          r.horizontalPadding,
                          14,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.divider.withAlpha(140)),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.purple.withAlpha(20),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: double.infinity,
                                height: r.isCompact ? 120 : 155,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                    colors: [AppColors.pastelPurple, AppColors.pastelBlue],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Icon(
                                      Icons.sign_language_rounded,
                                      size: r.sp(66),
                                      color: AppColors.primaryDark.withAlpha(200),
                                    ),
                                    Positioned(
                                      bottom: 12,
                                      left: 12,
                                      child: Material(
                                        color: Colors.white,
                                        shape: const CircleBorder(),
                                        elevation: 3,
                                        child: InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => const SignLanguageCameraScreen(),
                                            ),
                                          ),
                                          child: const Padding(
                                            padding: EdgeInsets.all(10),
                                            child: Icon(
                                              Icons.camera_alt_rounded,
                                              color: AppColors.purple,
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'تعلم لغة الإشارة',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: r.sp(19),
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'اكتشف طريقة الإشارة للأحرف والكلمات\nالشائعة بسهولة',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: r.sp(13),
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 46,
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          _scrollController.animateTo(
                                            260,
                                            duration: const Duration(milliseconds: 350),
                                            curve: Curves.easeOut,
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.purple,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(24),
                                          ),
                                        ),
                                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                                        label: const Text(
                                          'ابدأ التعلم',
                                          style: TextStyle(fontFamily: 'Cairo', fontSize: 14),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    height: 46,
                                    child: OutlinedButton.icon(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const SignLanguageCameraScreen(),
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                      ),
                                      icon: const Icon(Icons.videocam_rounded, size: 19),
                                      label: const Text(
                                        'الكاميرا',
                                        style: TextStyle(fontFamily: 'Cairo', fontSize: 13.5),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Search bar
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          r.horizontalPadding,
                          0,
                          r.horizontalPadding,
                          12,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _searchQuery = val.trim()),
                          decoration: const InputDecoration(
                            hintText: 'ابحث عن حرف أو إشارة...',
                            prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMuted),
                          ),
                          style: const TextStyle(fontFamily: 'Cairo'),
                        ),
                      ),
                    ),

                    // Grid of signs
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        r.horizontalPadding,
                        0,
                        r.horizontalPadding,
                        24,
                      ),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: r.gridColumns(phone: 2, tablet: 4),
                          childAspectRatio: r.cardAspectRatio(phone: 0.88, compact: 0.82, tablet: 0.9),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final entry = filtered[index];
                            final imageIndex = entry.key;
                            final letter = entry.value;

                            return Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                onTap: () => _showSignDetail(context, letter, imageIndex),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.divider.withAlpha(140)),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        letter,
                                        style: TextStyle(
                                          fontSize: r.sp(24),
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryDark,
                                          fontFamily: 'Cairo',
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Expanded(
                                        child: Container(
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(14),
                                            child: Image.asset(
                                              'assets/images/$imageIndex.png',
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, _, _) => const Icon(
                                                Icons.sign_language_rounded,
                                                size: 40,
                                                color: AppColors.purple,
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
                          },
                          childCount: filtered.length,
                        ),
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

  void _showSignDetail(BuildContext context, String letter, int imageIndex) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => SafeArea(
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
                'حرف: $letter',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  fontFamily: 'Cairo',
                ),
              ),
              const SizedBox(height: 14),
              Container(
                height: 170,
                width: 170,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.purple.withAlpha(70), width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/$imageIndex.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.sign_language_rounded,
                      size: 60,
                      color: AppColors.purple,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SignLanguageCameraScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.purple),
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text(
                    'جرّب الإشارة في الكاميرا الآن',
                    style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700),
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
