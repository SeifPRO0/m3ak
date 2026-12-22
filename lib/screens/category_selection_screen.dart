import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/service_card.dart';
import 'home_screen.dart';

/// Screen 5: Select Assistance Category (اختر فئة المساعدة).
class CategorySelectionScreen extends StatefulWidget {
  const CategorySelectionScreen({super.key});

  @override
  State<CategorySelectionScreen> createState() => _CategorySelectionScreenState();
}

class _CategorySelectionScreenState extends State<CategorySelectionScreen> {
  String _selected = AppState.instance.selectedCategory;

  static const List<_CategoryChoice> _choices = [
    _CategoryChoice(
      id: 'autism',
      title: 'التوحد',
      icon: Icons.extension_rounded,
      bg: AppColors.pastelYellow,
      accent: AppColors.pastelYellowAccent,
    ),
    _CategoryChoice(
      id: 'down',
      title: 'متلازمة\nداون',
      icon: Icons.child_care_rounded,
      bg: AppColors.pastelPeach,
      accent: AppColors.pastelPeachAccent,
    ),
    _CategoryChoice(
      id: 'hearing',
      title: 'ذوي الإعاقة\nالسمعية',
      icon: Icons.hearing_rounded,
      bg: AppColors.pastelBlue,
      accent: AppColors.pastelBlueAccent,
    ),
    _CategoryChoice(
      id: 'vision',
      title: 'ذوي الإعاقة\nالبصرية',
      icon: Icons.visibility_off_rounded,
      bg: AppColors.pastelPurple,
      accent: AppColors.pastelPurpleAccent,
    ),
  ];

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
                title: 'اختر فئة المساعدة',
                subtitle: 'من فضلك اختر الفئة التي تحتاج\nإلى المساعدة فيها',
              ),
              Expanded(
                child: GridView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.horizontalPadding + 4,
                    vertical: r.gap(16),
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: r.gridColumns(phone: 2, tablet: 2),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: r.cardAspectRatio(phone: 0.92, compact: 0.85, tablet: 1.25),
                  ),
                  itemCount: _choices.length,
                  itemBuilder: (context, index) {
                    final item = _choices[index];
                    final selected = _selected == item.id;
                    return Material(
                      color: item.bg,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => setState(() => _selected = item.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: selected ? AppColors.primaryDark : Colors.white,
                              width: selected ? 2.5 : 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: selected
                                    ? AppColors.primaryDark.withAlpha(42)
                                    : item.accent.withAlpha(22),
                                blurRadius: selected ? 16 : 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              if (selected)
                                const Align(
                                  alignment: Alignment.topLeft,
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primaryDark,
                                    size: 24,
                                  ),
                                ),
                              Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: r.sp(66),
                                      height: r.sp(66),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withAlpha(225),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        item.icon,
                                        size: r.sp(36),
                                        color: item.accent,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Flexible(
                                      child: Text(
                                        item.title,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: r.sp(15.5),
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryDark,
                                          height: 1.25,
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
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.horizontalPadding + 6,
                  8,
                  r.horizontalPadding + 6,
                  r.gap(20),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_selected.isNotEmpty) {
                        AppState.instance.setCategory(_selected);
                      }
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const HomeScreen()),
                      );
                    },
                    child: const Text('التالي'),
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

class _CategoryChoice {
  final String id;
  final String title;
  final IconData icon;
  final Color bg;
  final Color accent;

  const _CategoryChoice({
    required this.id,
    required this.title,
    required this.icon,
    required this.bg,
    required this.accent,
  });
}
