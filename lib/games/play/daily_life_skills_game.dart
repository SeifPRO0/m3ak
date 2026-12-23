import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

class _SkillStep {
  final String title;
  final String instruction;
  final IconData icon;
  final Color color;

  const _SkillStep({
    required this.title,
    required this.instruction,
    required this.icon,
    required this.color,
  });
}

class _SkillActivity {
  final String name;
  final IconData icon;
  final List<_SkillStep> steps;

  const _SkillActivity({
    required this.name,
    required this.icon,
    required this.steps,
  });
}

/// لعبة المهارات اليومية (خطوة بخطوة)
class DailyLifeSkillsGame extends StatefulWidget {
  const DailyLifeSkillsGame({super.key});

  @override
  State<DailyLifeSkillsGame> createState() => _DailyLifeSkillsGameState();
}

class _DailyLifeSkillsGameState extends State<DailyLifeSkillsGame> {
  static const _gameId = 'daily_life_skills';

  static const List<_SkillActivity> _activities = [
    _SkillActivity(
      name: 'غسل اليدين',
      icon: Icons.clean_hands_rounded,
      steps: [
        _SkillStep(
          title: 'أفتح الصنبور',
          instruction: 'أبلل يديّ بالماء النظيف الدافئ.',
          icon: Icons.water_drop_rounded,
          color: Color(0xFF1A6A86),
        ),
        _SkillStep(
          title: 'أضع الصابون',
          instruction: 'أضع قليلاً من الصابون على يديّ.',
          icon: Icons.soap_rounded,
          color: Color(0xFF2E7D6B),
        ),
        _SkillStep(
          title: 'أفرك يديّ جيداً',
          instruction: 'أفرك الكفين وبين الأصابع بهدوء.',
          icon: Icons.wash_rounded,
          color: Color(0xFF0E4D64),
        ),
        _SkillStep(
          title: 'أشطف يديّ بالماء',
          instruction: 'أغسل الصابون جيداً ثم أغلق الصنبور.',
          icon: Icons.opacity_rounded,
          color: Color(0xFF3E78A3),
        ),
        _SkillStep(
          title: 'أجفف يديّ',
          instruction: 'أستخدم المنشفة النظيفة لتجفيف يديّ.',
          icon: Icons.dry_cleaning_rounded,
          color: Color(0xFF8E6334),
        ),
      ],
    ),
    _SkillActivity(
      name: 'ارتداء الملابس',
      icon: Icons.checkroom_rounded,
      steps: [
        _SkillStep(
          title: 'أجهز ملابسي',
          instruction: 'أختار ملابس نظيفة ومناسبة لليوم.',
          icon: Icons.checkroom_rounded,
          color: Color(0xFF8E6334),
        ),
        _SkillStep(
          title: 'أرتدي القميص',
          instruction: 'أضع ذراعيّ في الأكمام برفق.',
          icon: Icons.accessibility_new_rounded,
          color: Color(0xFF0E4D64),
        ),
        _SkillStep(
          title: 'أرتدي البنطال',
          instruction: 'أجلس وأرتدي البنطال خطوة بخطوة.',
          icon: Icons.airline_seat_recline_normal_rounded,
          color: Color(0xFF2E7D6B),
        ),
        _SkillStep(
          title: 'أرتدي الحذاء',
          instruction: 'أضع الحذاء في كل قدم وأتأكد أنه مريح.',
          icon: Icons.directions_walk_rounded,
          color: Color(0xFFD99528),
        ),
        _SkillStep(
          title: 'أنا جاهز!',
          instruction: 'أنظر في المرآة وأبتسم، أنا أنيق ومستعد!',
          icon: Icons.sentiment_very_satisfied_rounded,
          color: Color(0xFF2E7D6B),
        ),
      ],
    ),
  ];

  int _activityIndex = 0;
  int _stepIndex = 0;
  final Set<int> _doneSteps = {};
  bool _confetti = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_speakCurrent);
  }

  void _reset() {
    setState(() {
      _stepIndex = 0;
      _doneSteps.clear();
      _confetti = false;
    });
    _speakCurrent();
  }

  void _switchActivity(int idx) {
    setState(() {
      _activityIndex = idx;
      _stepIndex = 0;
      _doneSteps.clear();
      _confetti = false;
    });
    _speakCurrent();
  }

  void _speakCurrent() {
    final step = _activities[_activityIndex].steps[_stepIndex];
    MaakGamesProgress.instance.speak('${step.title}. ${step.instruction}');
  }

  void _completeStep() {
    final activity = _activities[_activityIndex];
    setState(() => _doneSteps.add(_stepIndex));

    if (_stepIndex + 1 < activity.steps.length) {
      setState(() => _stepIndex++);
      _speakCurrent();
    } else {
      setState(() => _confetti = true);
      showGameCompleteDialog(
        context: context,
        gameId: _gameId,
        stars: 3,
        message: 'أتممت مهارة "${activity.name}" خطوة بخطوة!',
        onReplay: _reset,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = _activities[_activityIndex];
    final step = activity.steps[_stepIndex];
    final progress = _doneSteps.length / activity.steps.length;
    final stars = _doneSteps.length == activity.steps.length
        ? 3
        : (_doneSteps.length >= 3 ? 2 : (_doneSteps.isNotEmpty ? 1 : 0));

    return GameShell(
      title: 'المهارات اليومية',
      subtitle: 'خطوات بسيطة للاعتماد على النفس',
      progress: progress,
      stars: stars,
      showConfetti: _confetti,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Activity selector
            Row(
              children: List.generate(_activities.length, (i) {
                final a = _activities[i];
                final selected = i == _activityIndex;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 6 : 0, right: i == 1 ? 6 : 0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _switchActivity(i),
                      child: Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: selected ? MaakGamesTheme.primary : MaakGamesTheme.secondary,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(a.icon, color: selected ? Colors.white : MaakGamesTheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              a.name,
                              style: MaakGamesTheme.heading(
                                size: 15,
                                color: selected ? Colors.white : MaakGamesTheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),

            // Current step big card
            InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: _speakCurrent,
              child: Container(
                padding: const EdgeInsets.all(26),
                decoration: MaakGamesTheme.calmCard(
                  color: MaakGamesTheme.accent,
                  borderColor: step.color.withAlpha(110),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'الخطوة ${_stepIndex + 1} من ${activity.steps.length}',
                        style: MaakGamesTheme.heading(size: 14, color: step.color),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: step.color.withAlpha(90), width: 3),
                      ),
                      child: Icon(step.icon, size: 58, color: step.color),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      step.title,
                      style: MaakGamesTheme.heading(size: 25, color: step.color),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.instruction,
                      textAlign: TextAlign.center,
                      style: MaakGamesTheme.body(size: 18, color: MaakGamesTheme.textPrimary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Big action button
            SizedBox(
              height: 62,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MaakGamesTheme.success,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                onPressed: _completeStep,
                icon: const Icon(Icons.check_circle_rounded, size: 30),
                label: Text(
                  _stepIndex + 1 < activity.steps.length ? 'أنجزت هذه الخطوة!' : 'أكملت المهارة كلها!',
                  style: MaakGamesTheme.heading(size: 19, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Step checklist
            ...List.generate(activity.steps.length, (i) {
              final s = activity.steps[i];
              final done = _doneSteps.contains(i);
              final current = i == _stepIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: done
                        ? MaakGamesTheme.successBg
                        : current
                            ? MaakGamesTheme.secondary
                            : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: done
                          ? MaakGamesTheme.success
                          : current
                              ? MaakGamesTheme.primary
                              : MaakGamesTheme.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        done ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: done ? MaakGamesTheme.success : MaakGamesTheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${i + 1}. ${s.title}',
                          style: MaakGamesTheme.heading(
                            size: 15,
                            color: done ? MaakGamesTheme.success : MaakGamesTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
