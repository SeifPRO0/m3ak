import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

class _TripStage {
  final String title;
  final String question;
  final IconData icon;
  final Color color;
  final bool showTrafficLight;
  final int activeLight; // 0: red, 1: yellow, 2: green
  final List<String> choices;
  final int correctIndex;
  final String feedback;

  const _TripStage({
    required this.title,
    required this.question,
    required this.icon,
    required this.color,
    this.showTrafficLight = false,
    this.activeLight = 0,
    required this.choices,
    required this.correctIndex,
    required this.feedback,
  });
}

/// لعبة رحلة المواصلات (إشارات المرور وركوب الحافلة)
class TransportationTripGame extends StatefulWidget {
  const TransportationTripGame({super.key});

  @override
  State<TransportationTripGame> createState() => _TransportationTripGameState();
}

class _TransportationTripGameState extends State<TransportationTripGame> {
  static const _gameId = 'transportation_trip';

  static const List<_TripStage> _stages = [
    _TripStage(
      title: 'إشارة حمراء',
      question: 'إشارة المرور لونها أحمر. ماذا أفعل؟',
      icon: Icons.traffic_rounded,
      color: Color(0xFFC95A5A),
      showTrafficLight: true,
      activeLight: 0,
      choices: ['قف وانتظر', 'امشِ بسرعة'],
      correctIndex: 0,
      feedback: 'أحسنت! الإشارة الحمراء تعني قف وانتظر بأمان.',
    ),
    _TripStage(
      title: 'إشارة خضراء',
      question: 'الآن أصبحت الإشارة خضراء. ماذا أفعل؟',
      icon: Icons.directions_walk_rounded,
      color: Color(0xFF2E7D6B),
      showTrafficLight: true,
      activeLight: 2,
      choices: ['أقف ولا أتحرك', 'امشِ وأعبر من ممر المشاة'],
      correctIndex: 1,
      feedback: 'رائع! الإشارة الخضراء تعني امشِ بحذر.',
    ),
    _TripStage(
      title: 'محطة الباص',
      question: 'أريد ركوب الحافلة. أين أنتظرها؟',
      icon: Icons.directions_bus_rounded,
      color: Color(0xFF0E4D64),
      choices: ['في محطة الباص المخصصة', 'في منتصف الشارع'],
      correctIndex: 0,
      feedback: 'ممتاز! ننتظر الحافلة دائماً في محطة الباص.',
    ),
    _TripStage(
      title: 'داخل الحافلة',
      question: 'ركبت الحافلة بنجاح. ما هو التصرف الآمن؟',
      icon: Icons.event_seat_rounded,
      color: Color(0xFF1D6B63),
      choices: ['أجلس بهدوء في مقعدي', 'أتحرك أثناء سير الحافلة'],
      correctIndex: 0,
      feedback: 'بطل! الجلوس بهدوء يحافظ على سلامتك.',
    ),
  ];

  int _stage = 0;
  int? _picked;
  bool _passed = false;
  int _mistakes = 0;
  bool _confetti = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_speakStage);
  }

  void _reset() {
    setState(() {
      _stage = 0;
      _picked = null;
      _passed = false;
      _mistakes = 0;
      _confetti = false;
    });
    _speakStage();
  }

  void _speakStage() {
    final s = _stages[_stage];
    MaakGamesProgress.instance.speak('${s.title}. ${s.question}');
  }

  void _choose(int i) {
    if (_passed) return;
    final s = _stages[_stage];
    setState(() => _picked = i);

    if (i == s.correctIndex) {
      setState(() {
        _passed = true;
        _confetti = true;
      });
      MaakGamesProgress.instance.speak(s.feedback);
    } else {
      _mistakes++;
      MaakGamesProgress.instance.speak('حاول مرة أخرى لتصل بأمان');
    }
  }

  void _next() {
    if (_stage + 1 < _stages.length) {
      setState(() {
        _stage++;
        _picked = null;
        _passed = false;
        _confetti = false;
      });
      _speakStage();
    } else {
      final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);
      showGameCompleteDialog(
        context: context,
        gameId: _gameId,
        stars: stars,
        message: 'أكملت رحلة المواصلات بأمان واتبعت كل الإشارات!',
        onReplay: _reset,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _stages[_stage];
    final progress = (_stage + (_passed ? 1 : 0)) / _stages.length;
    final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);

    return GameShell(
      title: 'رحلة المواصلات',
      subtitle: 'اتبع إشارات المرور واركب الحافلة بأمان',
      progress: progress,
      stars: _passed && _stage == _stages.length - 1 ? stars : (_stage >= 2 ? 2 : (_stage >= 1 ? 1 : 0)),
      showConfetti: _confetti,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bus journey mini progress bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: MaakGamesTheme.secondary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_stages.length, (i) {
                  final active = i == _stage;
                  final done = i < _stage || (i == _stage && _passed);
                  return Container(
                    width: active ? 46 : 36,
                    height: active ? 46 : 36,
                    decoration: BoxDecoration(
                      color: done
                          ? MaakGamesTheme.success
                          : active
                              ? MaakGamesTheme.primary
                              : Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : _stages[i].icon,
                      color: done || active ? Colors.white : MaakGamesTheme.primary,
                      size: active ? 24 : 20,
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 18),

            // Scene card
            InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: _speakStage,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: MaakGamesTheme.calmCard(
                  color: MaakGamesTheme.accent,
                  borderColor: s.color.withAlpha(110),
                ),
                child: Column(
                  children: [
                    if (s.showTrafficLight)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2D33),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            _LightDot(
                              color: const Color(0xFFD94343),
                              active: s.activeLight == 0,
                              label: 'قف',
                            ),
                            const SizedBox(height: 10),
                            _LightDot(
                              color: const Color(0xFFE6A817),
                              active: s.activeLight == 1,
                              label: 'استعد',
                            ),
                            const SizedBox(height: 10),
                            _LightDot(
                              color: const Color(0xFF2E9A62),
                              active: s.activeLight == 2,
                              label: 'امشِ',
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        width: 102,
                        height: 102,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: s.color, width: 3),
                        ),
                        child: Icon(s.icon, size: 54, color: s.color),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      s.title,
                      style: MaakGamesTheme.heading(size: 22, color: s.color),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.question,
                      textAlign: TextAlign.center,
                      style: MaakGamesTheme.heading(size: 19),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            ...List.generate(s.choices.length, (i) {
              final isSelected = _picked == i;
              final isRight = isSelected && i == s.correctIndex;
              final isWrong = isSelected && i != s.correctIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _choose(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    decoration: BoxDecoration(
                      color: isRight
                          ? MaakGamesTheme.successBg
                          : isWrong
                              ? MaakGamesTheme.gentleErrorBg
                              : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isRight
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
                          isRight
                              ? Icons.check_circle_rounded
                              : isWrong
                                  ? Icons.refresh_rounded
                                  : Icons.touch_app_rounded,
                          color: isRight
                              ? MaakGamesTheme.success
                              : isWrong
                                  ? MaakGamesTheme.gentleError
                                  : MaakGamesTheme.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            s.choices[i],
                            style: MaakGamesTheme.heading(size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

            if (_passed) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MaakGamesTheme.successBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  s.feedback,
                  textAlign: TextAlign.center,
                  style: MaakGamesTheme.body(size: 16, color: MaakGamesTheme.success),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 58,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MaakGamesTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: _next,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    _stage + 1 < _stages.length ? 'المحطة التالية' : 'إنهاء الرحلة',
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

class _LightDot extends StatelessWidget {
  final Color color;
  final bool active;
  final String label;

  const _LightDot({
    required this.color,
    required this.active,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: active ? color : color.withAlpha(55),
        shape: BoxShape.circle,
        border: active ? Border.all(color: Colors.white, width: 2.5) : null,
      ),
      child: active
          ? Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: MaakGamesTheme.fontFamily,
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          : null,
    );
  }
}
