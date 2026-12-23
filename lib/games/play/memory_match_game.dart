import 'dart:async';
import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

class _MemIcon {
  final String label;
  final IconData icon;
  final Color color;

  const _MemIcon(this.label, this.icon, this.color);
}

class _MemCard {
  final int pairId;
  final _MemIcon item;
  bool flipped = false;
  bool matched = false;

  _MemCard({required this.pairId, required this.item});
}

/// لعبة الذاكرة والانتباه بمستويات متدرجة (4، 6، 8 بطاقات)
class MemoryMatchGame extends StatefulWidget {
  const MemoryMatchGame({super.key});

  @override
  State<MemoryMatchGame> createState() => _MemoryMatchGameState();
}

class _MemoryMatchGameState extends State<MemoryMatchGame> {
  static const _gameId = 'memory_match';

  static const List<_MemIcon> _pool = [
    _MemIcon('بيت', Icons.home_rounded, Color(0xFF0E4D64)),
    _MemIcon('كوب ماء', Icons.local_drink_rounded, Color(0xFF1A6A86)),
    _MemIcon('تفاحة', Icons.eco_rounded, Color(0xFF2E7D6B)),
    _MemIcon('كتاب', Icons.menu_book_rounded, Color(0xFF8E6334)),
  ];

  int _cardCount = 4; // 4, 6, or 8
  late List<_MemCard> _deck;
  int? _firstIndex;
  int? _secondIndex;
  bool _lock = false;
  int _moves = 0;
  bool _confetti = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _setup(_cardCount);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _setup(int count) {
    _hideTimer?.cancel();
    final pairs = count ~/ 2;
    final list = <_MemCard>[];
    for (int i = 0; i < pairs; i++) {
      list.add(_MemCard(pairId: i, item: _pool[i]));
      list.add(_MemCard(pairId: i, item: _pool[i]));
    }
    list.shuffle();
    setState(() {
      _cardCount = count;
      _deck = list;
      _firstIndex = null;
      _secondIndex = null;
      _lock = false;
      _moves = 0;
      _confetti = false;
    });
  }

  void _flip(int idx) {
    if (_lock) return;
    final card = _deck[idx];
    if (card.flipped || card.matched) return;

    setState(() {
      card.flipped = true;
      _confetti = false;
    });
    MaakGamesProgress.instance.speak(card.item.label);

    if (_firstIndex == null) {
      _firstIndex = idx;
      return;
    }

    _secondIndex = idx;
    _moves++;
    final first = _deck[_firstIndex!];
    final second = _deck[_secondIndex!];

    if (first.pairId == second.pairId) {
      setState(() {
        first.matched = true;
        second.matched = true;
        _firstIndex = null;
        _secondIndex = null;
        _confetti = true;
      });
      MaakGamesProgress.instance.speak('رائع! تطابق ${first.item.label}');

      final allDone = _deck.every((c) => c.matched);
      if (allDone) {
        final pairs = _cardCount ~/ 2;
        final stars = _moves <= pairs + 1 ? 3 : (_moves <= pairs + 3 ? 2 : 1);
        Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          showGameCompleteDialog(
            context: context,
            gameId: _gameId,
            stars: stars,
            message: 'وجدت جميع البطاقات المتشابهة في $_moves محاولات!',
            onReplay: () => _setup(_cardCount),
          );
        });
      }
    } else {
      _lock = true;
      _hideTimer = Timer(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        setState(() {
          first.flipped = false;
          second.flipped = false;
          _firstIndex = null;
          _secondIndex = null;
          _lock = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final matchedPairs = _deck.where((c) => c.matched).length ~/ 2;
    final totalPairs = _cardCount ~/ 2;
    final progress = matchedPairs / totalPairs;

    return GameShell(
      title: 'الذاكرة والانتباه',
      subtitle: 'اعثر على كل بطاقتين متشابهتين',
      progress: progress,
      stars: matchedPairs == totalPairs ? 3 : (matchedPairs >= (totalPairs / 2).ceil() ? 2 : (matchedPairs > 0 ? 1 : 0)),
      showConfetti: _confetti,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // Level selector (4, 6, 8 cards)
            Row(
              children: [4, 6, 8].map((count) {
                final selected = count == _cardCount;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _setup(count),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: selected ? MaakGamesTheme.primary : MaakGamesTheme.secondary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Text(
                            '$count بطاقات',
                            style: MaakGamesTheme.heading(
                              size: 15,
                              color: selected ? Colors.white : MaakGamesTheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text(
              'المحاولات: $_moves  •  الأزواج المكتشفة: $matchedPairs / $totalPairs',
              style: MaakGamesTheme.body(size: 15, color: MaakGamesTheme.primary),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _cardCount == 4 ? 2 : 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: _cardCount == 8 ? 1.45 : 1.05,
                ),
                itemCount: _deck.length,
                itemBuilder: (context, idx) {
                  final card = _deck[idx];
                  final showFront = card.flipped || card.matched;
                  return GestureDetector(
                    onTap: () => _flip(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      decoration: BoxDecoration(
                        color: card.matched
                            ? MaakGamesTheme.successBg
                            : showFront
                                ? Colors.white
                                : MaakGamesTheme.primary,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: card.matched
                              ? MaakGamesTheme.success
                              : showFront
                                  ? card.item.color
                                  : MaakGamesTheme.primary,
                          width: 2.2,
                        ),
                      ),
                      child: Center(
                        child: showFront
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    card.item.icon,
                                    size: _cardCount == 8 ? 38 : 48,
                                    color: card.item.color,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    card.item.label,
                                    style: MaakGamesTheme.heading(
                                      size: _cardCount == 8 ? 15 : 17,
                                    ),
                                  ),
                                ],
                              )
                            : const Icon(
                                Icons.help_outline_rounded,
                                size: 42,
                                color: Colors.white,
                              ),
                      ),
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
