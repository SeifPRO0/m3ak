import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

class _ScheduleTask {
  final int order;
  final String title;
  final String spoken;
  final String timeHint;
  final IconData icon;
  final Color color;

  const _ScheduleTask({
    required this.order,
    required this.title,
    required this.spoken,
    required this.timeHint,
    required this.icon,
    required this.color,
  });
}

/// لعبة الجدول اليومي المصور (ordered tap + drag-and-drop support)
class VisualScheduleGame extends StatefulWidget {
  const VisualScheduleGame({super.key});

  @override
  State<VisualScheduleGame> createState() => _VisualScheduleGameState();
}

class _VisualScheduleGameState extends State<VisualScheduleGame> {
  static const _gameId = 'visual_schedule';

  static const List<_ScheduleTask> _tasks = [
    _ScheduleTask(
      order: 1,
      title: 'الاستيقاظ',
      spoken: 'الخطوة الأولى: الاستيقاظ في الصباح',
      timeHint: 'الصباح',
      icon: Icons.wb_sunny_rounded,
      color: Color(0xFFD99528),
    ),
    _ScheduleTask(
      order: 2,
      title: 'غسل الأسنان',
      spoken: 'الخطوة الثانية: غسل الأسنان',
      timeHint: 'بعد الاستيقاظ',
      icon: Icons.clean_hands_rounded,
      color: Color(0xFF1A6A86),
    ),
    _ScheduleTask(
      order: 3,
      title: 'الإفطار',
      spoken: 'الخطوة الثالثة: تناول الإفطار الصحي',
      timeHint: 'صباحاً',
      icon: Icons.free_breakfast_rounded,
      color: Color(0xFF2E7D6B),
    ),
    _ScheduleTask(
      order: 4,
      title: 'المذاكرة',
      spoken: 'الخطوة الرابعة: المذاكرة والتعلم',
      timeHint: 'نهاراً',
      icon: Icons.menu_book_rounded,
      color: Color(0xFF0E4D64),
    ),
    _ScheduleTask(
      order: 5,
      title: 'النوم',
      spoken: 'الخطوة الخامسة: النوم مبكراً',
      timeHint: 'المساء',
      icon: Icons.bedtime_rounded,
      color: Color(0xFF5A5B8E),
    ),
  ];

  late List<_ScheduleTask> _pool;
  final List<_ScheduleTask> _placed = [];
  int _mistakes = 0;
  String? _feedback;
  bool _isPositive = true;
  bool _confetti = false;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final shuffled = List<_ScheduleTask>.from(_tasks);
    // Deterministic gentle shuffle so it's always out of order
    shuffled.sort((a, b) => [3, 5, 1, 4, 2][a.order - 1].compareTo([3, 5, 1, 4, 2][b.order - 1]));
    setState(() {
      _pool = shuffled;
      _placed.clear();
      _mistakes = 0;
      _feedback = 'اضغط أو اسحب المهام بالترتيب الصحيح من الاستيقاظ حتى النوم';
      _isPositive = true;
      _confetti = false;
    });
  }

  void _tryPlace(_ScheduleTask task) {
    final expectedOrder = _placed.length + 1;
    if (task.order == expectedOrder) {
      setState(() {
        _pool.remove(task);
        _placed.add(task);
        _feedback = 'أحسنت! ${task.title} في المكان الصحيح';
        _isPositive = true;
        _confetti = false;
      });
      MaakGamesProgress.instance.speak('أحسنت! ${task.title}');

      if (_placed.length == _tasks.length) {
        setState(() => _confetti = true);
        final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);
        Future.delayed(const Duration(milliseconds: 500), () {
          if (!mounted) return;
          showGameCompleteDialog(
            context: context,
            gameId: _gameId,
            stars: stars,
            message: 'رتبت جدولك اليومي بالكامل بنجاح!',
            onReplay: _reset,
          );
        });
      }
    } else {
      setState(() {
        _mistakes++;
        _feedback = 'محاولة جميلة! ما الذي نفعله في الخطوة رقم $expectedOrder؟';
        _isPositive = false;
      });
      MaakGamesProgress.instance.speak('جرب مهمة أخرى للخطوة رقم $expectedOrder');
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _placed.length / _tasks.length;
    final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);

    return GameShell(
      title: 'الجدول اليومي المصور',
      subtitle: 'رتب مهام اليوم بالترتيب الصحيح',
      progress: progress,
      stars: _placed.length == _tasks.length ? stars : (_placed.length >= 3 ? 2 : (_placed.isNotEmpty ? 1 : 0)),
      showConfetti: _confetti,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Gentle feedback banner
            if (_feedback != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: _isPositive ? MaakGamesTheme.secondary : MaakGamesTheme.warningBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _isPositive ? MaakGamesTheme.border : MaakGamesTheme.warning.withAlpha(120),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isPositive ? Icons.lightbulb_outline_rounded : Icons.refresh_rounded,
                      color: _isPositive ? MaakGamesTheme.primary : MaakGamesTheme.warning,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _feedback!,
                        style: MaakGamesTheme.body(
                          size: 15,
                          color: MaakGamesTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),

            // Ordered slots (Drop target for next step)
            Text(
              'جدولي اليوم (${_placed.length} / ${_tasks.length})',
              style: MaakGamesTheme.heading(size: 18, color: MaakGamesTheme.primary),
            ),
            const SizedBox(height: 10),
            ...List.generate(_tasks.length, (index) {
              final stepNum = index + 1;
              final filled = index < _placed.length ? _placed[index] : null;
              final isNext = index == _placed.length;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DragTarget<_ScheduleTask>(
                  onWillAcceptWithDetails: (_) => isNext,
                  onAcceptWithDetails: (details) => _tryPlace(details.data),
                  builder: (context, candidateData, _) {
                    final isHover = candidateData.isNotEmpty;
                    return Container(
                      height: 68,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: filled != null
                            ? MaakGamesTheme.successBg
                            : isHover
                                ? MaakGamesTheme.secondary
                                : isNext
                                    ? MaakGamesTheme.accent
                                    : const Color(0xFFF7FAFA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: filled != null
                              ? MaakGamesTheme.success
                              : isNext || isHover
                                  ? MaakGamesTheme.primary
                                  : MaakGamesTheme.border,
                          width: isNext || isHover ? 2 : 1.4,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: filled != null
                                  ? MaakGamesTheme.success
                                  : MaakGamesTheme.primary.withAlpha(isNext ? 255 : 60),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: filled != null
                                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 22)
                                  : Text(
                                      '$stepNum',
                                      style: MaakGamesTheme.heading(size: 16, color: Colors.white),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          if (filled != null) ...[
                            Icon(filled.icon, color: filled.color, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                filled.title,
                                style: MaakGamesTheme.heading(size: 18),
                              ),
                            ),
                            Text(
                              filled.timeHint,
                              style: MaakGamesTheme.body(size: 13),
                            ),
                          ] else
                            Expanded(
                              child: Text(
                                isNext ? 'اختر المهمة رقم $stepNum أو اسحبها هنا' : 'الخطوة $stepNum',
                                style: MaakGamesTheme.body(
                                  size: 15,
                                  color: isNext
                                      ? MaakGamesTheme.primary
                                      : MaakGamesTheme.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              );
            }),

            if (_pool.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'المهام المتاحة (اضغط أو اسحب)',
                style: MaakGamesTheme.heading(size: 18, color: MaakGamesTheme.primary),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _pool.map((task) {
                  final card = Container(
                    width: 154,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: MaakGamesTheme.calmCard(
                      color: Colors.white,
                      borderColor: task.color.withAlpha(110),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: task.color.withAlpha(28),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(task.icon, color: task.color, size: 30),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          task.title,
                          textAlign: TextAlign.center,
                          style: MaakGamesTheme.heading(size: 16),
                        ),
                      ],
                    ),
                  );

                  return Draggable<_ScheduleTask>(
                    data: task,
                    feedback: Material(
                      color: Colors.transparent,
                      child: Opacity(opacity: 0.9, child: card),
                    ),
                    childWhenDragging: Opacity(opacity: 0.35, child: card),
                    child: GestureDetector(
                      onTap: () => _tryPlace(task),
                      child: card,
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
