import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

enum _EmotionType { happy, sad, angry, scared, surprised }

class _EmotionItem {
  final _EmotionType type;
  final String label;
  final String situation;
  final Color color;

  const _EmotionItem({
    required this.type,
    required this.label,
    required this.situation,
    required this.color,
  });
}

/// لعبة بطاقات المشاعر والتعبير
class EmotionCardsGame extends StatefulWidget {
  const EmotionCardsGame({super.key});

  @override
  State<EmotionCardsGame> createState() => _EmotionCardsGameState();
}

class _EmotionCardsGameState extends State<EmotionCardsGame> {
  static const _gameId = 'emotion_cards';

  static const List<_EmotionItem> _emotions = [
    _EmotionItem(
      type: _EmotionType.happy,
      label: 'سعيد',
      situation: 'حصلت على هدية جميلة ولعبت مع أصدقائي',
      color: Color(0xFF2E7D6B),
    ),
    _EmotionItem(
      type: _EmotionType.sad,
      label: 'حزين',
      situation: 'انكسرت لعبتي المفضلة وأريد أن أستريح',
      color: Color(0xFF3E78A3),
    ),
    _EmotionItem(
      type: _EmotionType.angry,
      label: 'غاضب',
      situation: 'شعرت بالغضب وأحتاج أن آخذ نفساً عميقاً',
      color: Color(0xFFC95A5A),
    ),
    _EmotionItem(
      type: _EmotionType.scared,
      label: 'خائف',
      situation: 'سمعت صوتاً عالياً مفاجئاً وأريد الأمان',
      color: Color(0xFF7B679A),
    ),
    _EmotionItem(
      type: _EmotionType.surprised,
      label: 'متفاجئ',
      situation: 'رأيت مفاجأة لم أكن أتوقعها أبداً!',
      color: Color(0xFFD99528),
    ),
  ];

  int _round = 0;
  int _correctFirstTry = 0;
  bool _hadMistakeThisRound = false;
  _EmotionType? _selected;
  bool _answeredRight = false;
  bool _confetti = false;

  void _reset() {
    setState(() {
      _round = 0;
      _correctFirstTry = 0;
      _hadMistakeThisRound = false;
      _selected = null;
      _answeredRight = false;
      _confetti = false;
    });
    _speakCurrent();
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_speakCurrent);
  }

  void _speakCurrent() {
    if (_round < _emotions.length) {
      final item = _emotions[_round];
      MaakGamesProgress.instance.speak('أي وجه يعبر عن شعور: ${item.label}؟');
    }
  }

  List<_EmotionItem> _optionsForRound() {
    final target = _emotions[_round];
    final others = _emotions.where((e) => e.type != target.type).toList();
    // Deterministic 4 choices including the target
    final picks = <_EmotionItem>[
      target,
      others[_round % others.length],
      others[(_round + 1) % others.length],
      others[(_round + 2) % others.length],
    ];
    picks.sort((a, b) => ((a.type.index + _round) % 5).compareTo((b.type.index + _round) % 5));
    return picks;
  }

  void _choose(_EmotionItem choice) {
    if (_answeredRight) return;
    final target = _emotions[_round];
    setState(() => _selected = choice.type);

    if (choice.type == target.type) {
      if (!_hadMistakeThisRound) _correctFirstTry++;
      setState(() {
        _answeredRight = true;
        _confetti = true;
      });
      MaakGamesProgress.instance.speak('أحسنت! هذا وجه ${target.label}');

      Future.delayed(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        if (_round + 1 < _emotions.length) {
          setState(() {
            _round++;
            _selected = null;
            _answeredRight = false;
            _hadMistakeThisRound = false;
            _confetti = false;
          });
          _speakCurrent();
        } else {
          final stars = _correctFirstTry >= 4 ? 3 : (_correctFirstTry >= 2 ? 2 : 1);
          showGameCompleteDialog(
            context: context,
            gameId: _gameId,
            stars: stars,
            message: 'تعرف على كل المشاعر والتعبيرات بنجاح!',
            onReplay: _reset,
          );
        }
      });
    } else {
      _hadMistakeThisRound = true;
      MaakGamesProgress.instance.speak('هذا وجه ${choice.label}. جرب البحث عن ${target.label}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = _emotions[_round];
    final options = _optionsForRound();
    final progress = (_round + (_answeredRight ? 1 : 0)) / _emotions.length;
    final stars = _correctFirstTry >= 4 ? 3 : (_correctFirstTry >= 2 ? 2 : (_correctFirstTry >= 1 ? 1 : 0));

    return GameShell(
      title: 'بطاقات المشاعر والتعبير',
      subtitle: 'اختر الوجه المطابق للشعور',
      progress: progress,
      stars: stars,
      showConfetti: _confetti,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Prompt card with TTS
            InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => MaakGamesProgress.instance.speak('${target.label}. ${target.situation}'),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: MaakGamesTheme.calmCard(
                  color: MaakGamesTheme.accent,
                  borderColor: target.color.withAlpha(110),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.volume_up_rounded, color: MaakGamesTheme.primary, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          'اختر الوجه الذي يعبر عن:',
                          style: MaakGamesTheme.body(size: 15, color: MaakGamesTheme.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      target.label,
                      style: MaakGamesTheme.heading(size: 30, color: target.color),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      target.situation,
                      textAlign: TextAlign.center,
                      style: MaakGamesTheme.body(size: 16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // 2x2 Grid of cartoon faces
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.98,
              children: options.map((opt) {
                final isSelected = _selected == opt.type;
                final isCorrect = isSelected && opt.type == target.type;
                final isWrong = isSelected && opt.type != target.type;

                return GestureDetector(
                  onTap: () => _choose(opt),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isCorrect
                          ? MaakGamesTheme.successBg
                          : isWrong
                              ? MaakGamesTheme.gentleErrorBg
                              : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isCorrect
                            ? MaakGamesTheme.success
                            : isWrong
                                ? MaakGamesTheme.gentleError
                                : MaakGamesTheme.border,
                        width: isSelected ? 2.8 : 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 90,
                          height: 90,
                          child: CustomPaint(
                            painter: _EmotionFacePainter(
                              type: opt.type,
                              accentColor: opt.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isSelected ? opt.label : 'اضغط للاختيار',
                          style: MaakGamesTheme.heading(
                            size: 16,
                            color: isCorrect
                                ? MaakGamesTheme.success
                                : isWrong
                                    ? MaakGamesTheme.gentleError
                                    : MaakGamesTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmotionFacePainter extends CustomPainter {
  final _EmotionType type;
  final Color accentColor;

  _EmotionFacePainter({required this.type, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;

    // Soft face fill
    canvas.drawCircle(c, r, Paint()..color = accentColor.withAlpha(38));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    final ink = Paint()
      ..color = MaakGamesTheme.textPrimary
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = MaakGamesTheme.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final leftEye = Offset(c.dx - r * 0.34, c.dy - r * 0.16);
    final rightEye = Offset(c.dx + r * 0.34, c.dy - r * 0.16);
    canvas.drawCircle(leftEye, r * 0.09, ink);
    canvas.drawCircle(rightEye, r * 0.09, ink);

    switch (type) {
      case _EmotionType.happy:
        final rect = Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.12),
          width: r * 0.85,
          height: r * 0.65,
        );
        canvas.drawArc(rect, 0.2, 2.74, false, stroke);
        break;
      case _EmotionType.sad:
        final rect = Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.48),
          width: r * 0.75,
          height: r * 0.55,
        );
        canvas.drawArc(rect, 3.4, 2.6, false, stroke);
        // Gentle tear drop
        canvas.drawCircle(
          Offset(rightEye.dx + 4, rightEye.dy + r * 0.25),
          r * 0.07,
          Paint()..color = const Color(0xFF4CA6D8),
        );
        break;
      case _EmotionType.angry:
        canvas.drawLine(
          Offset(leftEye.dx - r * 0.15, leftEye.dy - r * 0.28),
          Offset(leftEye.dx + r * 0.16, leftEye.dy - r * 0.14),
          stroke,
        );
        canvas.drawLine(
          Offset(rightEye.dx + r * 0.15, rightEye.dy - r * 0.28),
          Offset(rightEye.dx - r * 0.16, rightEye.dy - r * 0.14),
          stroke,
        );
        final rect = Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.45),
          width: r * 0.68,
          height: r * 0.4,
        );
        canvas.drawArc(rect, 3.4, 2.6, false, stroke);
        break;
      case _EmotionType.scared:
        canvas.drawArc(
          Rect.fromCenter(center: Offset(leftEye.dx, leftEye.dy - r * 0.2), width: r * 0.3, height: r * 0.16),
          3.3,
          2.8,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(rightEye.dx, rightEye.dy - r * 0.2), width: r * 0.3, height: r * 0.16),
          3.3,
          2.8,
          false,
          stroke,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.32), width: r * 0.34, height: r * 0.28),
          stroke,
        );
        break;
      case _EmotionType.surprised:
        canvas.drawCircle(Offset(c.dx, c.dy + r * 0.32), r * 0.19, stroke);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(leftEye.dx, leftEye.dy - r * 0.24), width: r * 0.32, height: r * 0.18),
          3.3,
          2.8,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(rightEye.dx, rightEye.dy - r * 0.24), width: r * 0.32, height: r * 0.18),
          3.3,
          2.8,
          false,
          stroke,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _EmotionFacePainter oldDelegate) =>
      oldDelegate.type != type;
}
