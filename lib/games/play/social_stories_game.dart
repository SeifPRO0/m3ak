import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

class _StoryStep {
  final String title;
  final String sceneText;
  final IconData icon;
  final Color color;
  final List<String> options;
  final int correctIndex;
  final String positiveFeedback;

  const _StoryStep({
    required this.title,
    required this.sceneText,
    required this.icon,
    required this.color,
    required this.options,
    required this.correctIndex,
    required this.positiveFeedback,
  });
}

class _SocialStory {
  final String name;
  final List<_StoryStep> steps;
  const _SocialStory({required this.name, required this.steps});
}

/// لعبة القصص الاجتماعية (مواقف حياتية مصورة من 3 خطوات)
class SocialStoriesGame extends StatefulWidget {
  const SocialStoriesGame({super.key});

  @override
  State<SocialStoriesGame> createState() => _SocialStoriesGameState();
}

class _SocialStoriesGameState extends State<SocialStoriesGame> {
  static const _gameId = 'social_stories';

  static const List<_SocialStory> _stories = [
    _SocialStory(
      name: 'المشاركة مع صديقي',
      steps: [
        _StoryStep(
          title: 'الخطوة 1: مقابلة صديقي',
          sceneText: 'قابلت صديقي في الحديقة. ماذا أقول له؟',
          icon: Icons.waving_hand_rounded,
          color: Color(0xFF0E4D64),
          options: ['أبتسم وأقول: أهلاً يا صديقي', 'أبتعد ولا أنظر إليه'],
          correctIndex: 0,
          positiveFeedback: 'التحية اللطيفة تجعل صديقك سعيداً!',
        ),
        _StoryStep(
          title: 'الخطوة 2: اللعب معاً',
          sceneText: 'صديقي يريد أن يلعب بالكرة معي. ماذا أفعل؟',
          icon: Icons.sports_soccer_rounded,
          color: Color(0xFF2E7D6B),
          options: ['آخذ الكرة وأجري وحدي', 'أشارك الكرة ونلعب بالتناوب'],
          correctIndex: 1,
          positiveFeedback: 'رائع! المشاركة تجعل اللعب أجمل.',
        ),
        _StoryStep(
          title: 'الخطوة 3: وقت الوداع',
          sceneText: 'انتهى وقت اللعب وسأعود للمنزل. ماذا أقول؟',
          icon: Icons.favorite_rounded,
          color: Color(0xFFD99528),
          options: ['شكراً، استمتعت باللعب معك، إلى اللقاء', 'أغادر بدون أي كلمة'],
          correctIndex: 0,
          positiveFeedback: 'ممتاز! قول شكراً وإلى اللقاء تصرف رائع.',
        ),
      ],
    ),
    _SocialStory(
      name: 'الاستئذان في الصف',
      steps: [
        _StoryStep(
          title: 'الخطوة 1: أريد أن أسأل',
          sceneText: 'لدي سؤال للمعلمة أثناء الدرس. ماذا أفعل؟',
          icon: Icons.pan_tool_rounded,
          color: Color(0xFF1A6A86),
          options: ['أرفع يدي بهدوء وأنتظر دوري', 'أصرخ بصوت عالٍ'],
          correctIndex: 0,
          positiveFeedback: 'أحسنت! رفع اليد بهدوء يساعد الجميع.',
        ),
        _StoryStep(
          title: 'الخطوة 2: أريد قلم زميلي',
          sceneText: 'نسيت قلمي وأريد استعارة قلم من زميلي. ماذا أقول؟',
          icon: Icons.edit_rounded,
          color: Color(0xFF2E7D6B),
          options: ['آخذ القلم من طاولته بدون كلام', 'من فضلك، هل يمكنني استعارة قلمك؟'],
          correctIndex: 1,
          positiveFeedback: 'رائع! الاستئذان يدل على الاحترام.',
        ),
        _StoryStep(
          title: 'الخطوة 3: إعادة القلم',
          sceneText: 'انتهيت من الكتابة بالقلم. ماذا أفعل؟',
          icon: Icons.volunteer_activism_rounded,
          color: Color(0xFF8E6334),
          options: ['أعيد القلم وأقول: شكراً لك', 'أترك القلم على الأرض'],
          correctIndex: 0,
          positiveFeedback: 'بطل! إعادة الأشياء وقول شكراً تصرف جميل.',
        ),
      ],
    ),
  ];

  int _storyIndex = 0;
  int _stepIndex = 0;
  int? _picked;
  bool _passed = false;
  int _mistakes = 0;
  bool _confetti = false;

  void _reset() {
    setState(() {
      _storyIndex = 0;
      _stepIndex = 0;
      _picked = null;
      _passed = false;
      _mistakes = 0;
      _confetti = false;
    });
    _speakStep();
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_speakStep);
  }

  void _speakStep() {
    final step = _stories[_storyIndex].steps[_stepIndex];
    MaakGamesProgress.instance.speak(step.sceneText);
  }

  void _selectOption(int index) {
    if (_passed) return;
    final step = _stories[_storyIndex].steps[_stepIndex];
    setState(() => _picked = index);

    if (index == step.correctIndex) {
      setState(() {
        _passed = true;
        _confetti = true;
      });
      MaakGamesProgress.instance.speak('أحسنت! ${step.positiveFeedback}');
    } else {
      _mistakes++;
      MaakGamesProgress.instance.speak('فكر مرة أخرى، ما هو التصرف اللطيف؟');
    }
  }

  void _next() {
    final story = _stories[_storyIndex];
    if (_stepIndex + 1 < story.steps.length) {
      setState(() {
        _stepIndex++;
        _picked = null;
        _passed = false;
        _confetti = false;
      });
      _speakStep();
    } else if (_storyIndex + 1 < _stories.length) {
      setState(() {
        _storyIndex++;
        _stepIndex = 0;
        _picked = null;
        _passed = false;
        _confetti = false;
      });
      _speakStep();
    } else {
      final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);
      showGameCompleteDialog(
        context: context,
        gameId: _gameId,
        stars: stars,
        message: 'اخترت التصرف الصحيح في جميع القصص الاجتماعية!',
        onReplay: _reset,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalSteps = _stories.fold<int>(0, (s, st) => s + st.steps.length);
    final completedSteps = (_storyIndex * 3) + _stepIndex + (_passed ? 1 : 0);
    final story = _stories[_storyIndex];
    final step = story.steps[_stepIndex];
    final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);

    return GameShell(
      title: 'القصص الاجتماعية',
      subtitle: story.name,
      progress: completedSteps / totalSteps,
      stars: completedSteps == totalSteps ? stars : (completedSteps >= 4 ? 2 : (completedSteps >= 1 ? 1 : 0)),
      showConfetti: _confetti,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 3-step dots indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final done = i < _stepIndex || (i == _stepIndex && _passed);
                final current = i == _stepIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Container(
                    width: current ? 44 : 28,
                    height: 12,
                    decoration: BoxDecoration(
                      color: done
                          ? MaakGamesTheme.success
                          : current
                              ? MaakGamesTheme.primary
                              : MaakGamesTheme.border,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),

            // Story card
            InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: _speakStep,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: MaakGamesTheme.calmCard(
                  color: MaakGamesTheme.accent,
                  borderColor: step.color.withAlpha(90),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: step.color.withAlpha(80), width: 2),
                      ),
                      child: Icon(step.icon, color: step.color, size: 46),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      step.title,
                      style: MaakGamesTheme.body(size: 14, color: step.color),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.sceneText,
                      textAlign: TextAlign.center,
                      style: MaakGamesTheme.heading(size: 21),
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.volume_up_rounded, size: 18, color: MaakGamesTheme.primary),
                        SizedBox(width: 6),
                        Text(
                          'اضغط للاستماع للقصة',
                          style: TextStyle(
                            fontFamily: MaakGamesTheme.fontFamily,
                            fontSize: 13,
                            color: MaakGamesTheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Options
            ...List.generate(step.options.length, (i) {
              final isSelected = _picked == i;
              final isCorrect = isSelected && i == step.correctIndex;
              final isWrong = isSelected && i != step.correctIndex;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _selectOption(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    decoration: BoxDecoration(
                      color: isCorrect
                          ? MaakGamesTheme.successBg
                          : isWrong
                              ? MaakGamesTheme.gentleErrorBg
                              : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isCorrect
                            ? MaakGamesTheme.success
                            : isWrong
                                ? MaakGamesTheme.gentleError
                                : MaakGamesTheme.border,
                        width: isSelected ? 2.5 : 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isCorrect
                              ? Icons.check_circle_rounded
                              : isWrong
                                  ? Icons.info_outline_rounded
                                  : Icons.touch_app_rounded,
                          color: isCorrect
                              ? MaakGamesTheme.success
                              : isWrong
                                  ? MaakGamesTheme.gentleError
                                  : MaakGamesTheme.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            step.options[i],
                            style: MaakGamesTheme.heading(size: 17),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

            if (_passed) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MaakGamesTheme.successBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  step.positiveFeedback,
                  textAlign: TextAlign.center,
                  style: MaakGamesTheme.body(size: 16, color: MaakGamesTheme.success),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MaakGamesTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: _next,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    'الخطوة التالية',
                    style: MaakGamesTheme.heading(size: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
