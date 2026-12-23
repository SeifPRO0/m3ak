import 'dart:math';
import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

enum _ShapeKind { circle, square, triangle, star }

class _ShapeRound {
  final _ShapeKind shape;
  final String shapeName;
  final String colorName;
  final Color color;

  const _ShapeRound({
    required this.shape,
    required this.shapeName,
    required this.colorName,
    required this.color,
  });
}

/// لعبة مطابقة الأشكال والألوان مع تأثير احتفالي (Confetti)
class ShapesAndColorsGame extends StatefulWidget {
  const ShapesAndColorsGame({super.key});

  @override
  State<ShapesAndColorsGame> createState() => _ShapesAndColorsGameState();
}

class _ShapesAndColorsGameState extends State<ShapesAndColorsGame> {
  static const _gameId = 'shapes_and_colors';

  static const List<_ShapeRound> _rounds = [
    _ShapeRound(
      shape: _ShapeKind.circle,
      shapeName: 'دائرة',
      colorName: 'أزرق',
      color: Color(0xFF1A6A86),
    ),
    _ShapeRound(
      shape: _ShapeKind.square,
      shapeName: 'مربع',
      colorName: 'أخضر',
      color: Color(0xFF2E7D6B),
    ),
    _ShapeRound(
      shape: _ShapeKind.triangle,
      shapeName: 'مثلث',
      colorName: 'برتقالي',
      color: Color(0xFFD99528),
    ),
    _ShapeRound(
      shape: _ShapeKind.star,
      shapeName: 'نجمة',
      colorName: 'أحمر هادئ',
      color: Color(0xFFC95A5A),
    ),
    _ShapeRound(
      shape: _ShapeKind.circle,
      shapeName: 'دائرة',
      colorName: 'ذهبي',
      color: Color(0xFFD4A024),
    ),
    _ShapeRound(
      shape: _ShapeKind.star,
      shapeName: 'نجمة',
      colorName: 'فيروزي',
      color: Color(0xFF1D6B63),
    ),
  ];

  int _roundIndex = 0;
  int _mistakes = 0;
  _ShapeKind? _picked;
  bool _matched = false;
  bool _confetti = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_speakPrompt);
  }

  void _reset() {
    setState(() {
      _roundIndex = 0;
      _mistakes = 0;
      _picked = null;
      _matched = false;
      _confetti = false;
    });
    _speakPrompt();
  }

  void _speakPrompt() {
    final r = _rounds[_roundIndex];
    MaakGamesProgress.instance.speak('طابق ${r.shapeName} بلون ${r.colorName}');
  }

  void _pick(_ShapeKind kind) {
    if (_matched) return;
    final target = _rounds[_roundIndex];
    setState(() => _picked = kind);

    if (kind == target.shape) {
      setState(() {
        _matched = true;
        _confetti = true;
      });
      MaakGamesProgress.instance.speak('رائع! هذه ${target.shapeName} لونها ${target.colorName}');

      Future.delayed(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        if (_roundIndex + 1 < _rounds.length) {
          setState(() {
            _roundIndex++;
            _picked = null;
            _matched = false;
            _confetti = false;
          });
          _speakPrompt();
        } else {
          final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);
          showGameCompleteDialog(
            context: context,
            gameId: _gameId,
            stars: stars,
            message: 'طابقت جميع الأشكال والألوان ببراعة!',
            onReplay: _reset,
          );
        }
      });
    } else {
      _mistakes++;
      MaakGamesProgress.instance.speak('حاول مرة أخرى، ابحث عن ${target.shapeName}');
    }
  }

  String _nameOf(_ShapeKind k) {
    switch (k) {
      case _ShapeKind.circle:
        return 'دائرة';
      case _ShapeKind.square:
        return 'مربع';
      case _ShapeKind.triangle:
        return 'مثلث';
      case _ShapeKind.star:
        return 'نجمة';
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = _rounds[_roundIndex];
    final progress = (_roundIndex + (_matched ? 1 : 0)) / _rounds.length;
    final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);

    return GameShell(
      title: 'الأشكال والألوان',
      subtitle: 'طابق الشكل مع شكله المشابه',
      progress: progress,
      stars: _matched && _roundIndex == _rounds.length - 1
          ? stars
          : (_roundIndex >= 4 ? 2 : (_roundIndex >= 1 ? 1 : 0)),
      showConfetti: _confetti,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Target shape card
            InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: _speakPrompt,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: MaakGamesTheme.calmCard(
                  color: MaakGamesTheme.accent,
                  borderColor: target.color.withAlpha(110),
                ),
                child: Column(
                  children: [
                    Text(
                      'ابحث عن الشكل المطابق:',
                      style: MaakGamesTheme.body(size: 16, color: MaakGamesTheme.primary),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: CustomPaint(
                        painter: _GeoShapePainter(
                          shape: target.shape,
                          color: target.color,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${target.shapeName} • ${target.colorName}',
                      style: MaakGamesTheme.heading(size: 22, color: target.color),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // 2x2 sorting cards
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.0,
              children: _ShapeKind.values.map((kind) {
                final isPicked = _picked == kind;
                final isRight = isPicked && kind == target.shape;
                final isWrong = isPicked && kind != target.shape;
                final displayColor = kind == target.shape
                    ? target.color
                    : MaakGamesTheme.primarySoft.withAlpha(170);

                return GestureDetector(
                  onTap: () => _pick(kind),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isRight
                          ? MaakGamesTheme.successBg
                          : isWrong
                              ? MaakGamesTheme.gentleErrorBg
                              : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isRight
                            ? MaakGamesTheme.success
                            : isWrong
                                ? MaakGamesTheme.gentleError
                                : MaakGamesTheme.border,
                        width: isPicked ? 3 : 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 78,
                          height: 78,
                          child: CustomPaint(
                            painter: _GeoShapePainter(
                              shape: kind,
                              color: displayColor,
                              outlinedOnly: !isRight,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _nameOf(kind),
                          style: MaakGamesTheme.heading(size: 18),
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

class _GeoShapePainter extends CustomPainter {
  final _ShapeKind shape;
  final Color color;
  final bool outlinedOnly;

  _GeoShapePainter({
    required this.shape,
    required this.color,
    this.outlinedOnly = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) * 0.44;
    final fill = Paint()
      ..color = outlinedOnly ? color.withAlpha(32) : color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round;

    switch (shape) {
      case _ShapeKind.circle:
        canvas.drawCircle(c, r, fill);
        canvas.drawCircle(c, r, stroke);
        break;
      case _ShapeKind.square:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 1.75, height: r * 1.75),
          const Radius.circular(14),
        );
        canvas.drawRRect(rect, fill);
        canvas.drawRRect(rect, stroke);
        break;
      case _ShapeKind.triangle:
        final path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 1.05, c.dy + r * 0.85)
          ..lineTo(c.dx - r * 1.05, c.dy + r * 0.85)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);
        break;
      case _ShapeKind.star:
        final path = Path();
        for (int i = 0; i < 10; i++) {
          final radius = i.isEven ? r * 1.06 : r * 0.48;
          final angle = -pi / 2 + i * pi / 5;
          final p = Offset(c.dx + cos(angle) * radius, c.dy + sin(angle) * radius);
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _GeoShapePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.color != color ||
      oldDelegate.outlinedOnly != outlinedOnly;
}
