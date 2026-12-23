import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

class _TalkingCard {
  final String symbol;
  final String name;
  final String example;
  final IconData icon;
  final Color color;

  const _TalkingCard({
    required this.symbol,
    required this.name,
    required this.example,
    required this.icon,
    required this.color,
  });
}

/// بازل الأرقام والحروف الناطقة
class TalkingNumbersLettersGame extends StatefulWidget {
  const TalkingNumbersLettersGame({super.key});

  @override
  State<TalkingNumbersLettersGame> createState() => _TalkingNumbersLettersGameState();
}

class _TalkingNumbersLettersGameState extends State<TalkingNumbersLettersGame> {
  static const _gameId = 'talking_numbers_letters';

  static const List<_TalkingCard> _numbers = [
    _TalkingCard(symbol: '1', name: 'واحد', example: 'شمس واحدة', icon: Icons.wb_sunny_rounded, color: Color(0xFFD99528)),
    _TalkingCard(symbol: '2', name: 'اثنان', example: 'طائران', icon: Icons.flutter_dash_rounded, color: Color(0xFF1A6A86)),
    _TalkingCard(symbol: '3', name: 'ثلاثة', example: 'ثلاث نجوم', icon: Icons.star_rounded, color: Color(0xFFE09F2E)),
    _TalkingCard(symbol: '4', name: 'أربعة', example: 'أربع زهرات', icon: Icons.local_florist_rounded, color: Color(0xFF2E7D6B)),
    _TalkingCard(symbol: '5', name: 'خمسة', example: 'خمسة أصابع', icon: Icons.back_hand_rounded, color: Color(0xFF0E4D64)),
    _TalkingCard(symbol: '6', name: 'ستة', example: 'ستة كتب', icon: Icons.menu_book_rounded, color: Color(0xFF8E6334)),
    _TalkingCard(symbol: '7', name: 'سبعة', example: 'سبعة ألوان قوس قزح', icon: Icons.looks_rounded, color: Color(0xFF5A6D9A)),
    _TalkingCard(symbol: '8', name: 'ثمانية', example: 'ثماني تفاحات', icon: Icons.eco_rounded, color: Color(0xFF2E7D6B)),
    _TalkingCard(symbol: '9', name: 'تسعة', example: 'تسع بالونات', icon: Icons.celebration_rounded, color: Color(0xFFC95A5A)),
    _TalkingCard(symbol: '10', name: 'عشرة', example: 'عشر نقاط مضيئة', icon: Icons.auto_awesome_rounded, color: Color(0xFF0E4D64)),
  ];

  static const List<_TalkingCard> _letters = [
    _TalkingCard(symbol: 'أ', name: 'ألف', example: 'أرنب', icon: Icons.pets_rounded, color: Color(0xFF0E4D64)),
    _TalkingCard(symbol: 'ب', name: 'باء', example: 'بيت', icon: Icons.home_rounded, color: Color(0xFF2E7D6B)),
    _TalkingCard(symbol: 'ت', name: 'تاء', example: 'تفاحة', icon: Icons.eco_rounded, color: Color(0xFFC95A5A)),
    _TalkingCard(symbol: 'ث', name: 'ثاء', example: 'ثوب', icon: Icons.checkroom_rounded, color: Color(0xFF8E6334)),
    _TalkingCard(symbol: 'ج', name: 'جيم', example: 'جمل', icon: Icons.landscape_rounded, color: Color(0xFFD99528)),
    _TalkingCard(symbol: 'ح', name: 'حاء', example: 'حليب', icon: Icons.local_drink_rounded, color: Color(0xFF1A6A86)),
    _TalkingCard(symbol: 'خ', name: 'خاء', example: 'خبز', icon: Icons.bakery_dining_rounded, color: Color(0xFF8E6334)),
    _TalkingCard(symbol: 'د', name: 'دال', example: 'دراجة', icon: Icons.pedal_bike_rounded, color: Color(0xFF0E4D64)),
    _TalkingCard(symbol: 'ر', name: 'راء', example: 'ريشة', icon: Icons.brush_rounded, color: Color(0xFF2E7D6B)),
    _TalkingCard(symbol: 'س', name: 'سين', example: 'سيارة', icon: Icons.directions_car_rounded, color: Color(0xFF3E78A3)),
    _TalkingCard(symbol: 'ش', name: 'شين', example: 'شمس', icon: Icons.wb_sunny_rounded, color: Color(0xFFD99528)),
    _TalkingCard(symbol: 'ق', name: 'قاف', example: 'قمر', icon: Icons.nightlight_round, color: Color(0xFF5A5B8E)),
    _TalkingCard(symbol: 'ك', name: 'كاف', example: 'كتاب', icon: Icons.menu_book_rounded, color: Color(0xFF0E4D64)),
    _TalkingCard(symbol: 'م', name: 'ميم', example: 'مدرسة', icon: Icons.school_rounded, color: Color(0xFF2E7D6B)),
    _TalkingCard(symbol: 'ن', name: 'نون', example: 'نجمة', icon: Icons.star_rounded, color: Color(0xFFE09F2E)),
    _TalkingCard(symbol: 'هـ', name: 'هاء', example: 'هلال', icon: Icons.bedtime_rounded, color: Color(0xFF1A6A86)),
  ];

  bool _showNumbers = true;
  final Set<String> _explored = {};
  _TalkingCard? _active;
  bool _confetti = false;
  bool _savedFull = false;

  void _tapCard(_TalkingCard card) {
    setState(() {
      _active = card;
      _explored.add(card.symbol);
    });
    MaakGamesProgress.instance.speak('${card.name}، مثل: ${card.example}');

    final currentList = _showNumbers ? _numbers : _letters;
    final doneInTab = currentList.every((c) => _explored.contains(c.symbol));
    if (doneInTab && !_savedFull) {
      _savedFull = true;
      setState(() => _confetti = true);
      MaakGamesProgress.instance.saveStars(_gameId, 3);
    } else if (_explored.length >= 4) {
      MaakGamesProgress.instance.saveStars(_gameId, 1);
    }
    if (_explored.length >= 10) {
      MaakGamesProgress.instance.saveStars(_gameId, 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = _showNumbers ? _numbers : _letters;
    final exploredInView = cards.where((c) => _explored.contains(c.symbol)).length;
    final progress = exploredInView / cards.length;
    final stars = _savedFull ? 3 : (_explored.length >= 10 ? 2 : (_explored.length >= 4 ? 1 : 0));

    return GameShell(
      title: 'الأرقام والحروف الناطقة',
      subtitle: 'اضغط على البطاقة لتستمع إلى نطقها',
      progress: progress,
      stars: stars,
      showConfetti: _confetti,
      child: Column(
        children: [
          // Toggle pills
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
            child: Row(
              children: [
                Expanded(
                  child: _TabPill(
                    label: 'الأرقام (1 - 10)',
                    icon: Icons.looks_one_rounded,
                    selected: _showNumbers,
                    onTap: () => setState(() {
                      _showNumbers = true;
                      _active = null;
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TabPill(
                    label: 'الحروف العربية',
                    icon: Icons.abc_rounded,
                    selected: !_showNumbers,
                    onTap: () => setState(() {
                      _showNumbers = false;
                      _active = null;
                    }),
                  ),
                ),
              ],
            ),
          ),

          // Preview card showing selected letter/number + example
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: _active == null ? null : () => _tapCard(_active!),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: MaakGamesTheme.calmCard(
                  color: MaakGamesTheme.accent,
                  borderColor: (_active?.color ?? MaakGamesTheme.border).withAlpha(110),
                ),
                child: _active == null
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.touch_app_rounded, color: MaakGamesTheme.primary, size: 30),
                          const SizedBox(width: 10),
                          Text(
                            'اضغط على أي بطاقة لسماع النطق والمثال',
                            style: MaakGamesTheme.body(size: 16, color: MaakGamesTheme.primary),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _active!.color, width: 2),
                            ),
                            child: Center(
                              child: Text(
                                _active!.symbol,
                                style: MaakGamesTheme.heading(size: 36, color: _active!.color),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _active!.name,
                                  style: MaakGamesTheme.heading(size: 24, color: _active!.color),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'مثال: ${_active!.example}',
                                  style: MaakGamesTheme.body(size: 17, color: MaakGamesTheme.textPrimary),
                                ),
                              ],
                            ),
                          ),
                          Icon(_active!.icon, size: 42, color: _active!.color),
                        ],
                      ),
              ),
            ),
          ),

          // Cards grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(18),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.92,
              ),
              itemCount: cards.length,
              itemBuilder: (context, index) {
                final card = cards[index];
                final isSelected = _active?.symbol == card.symbol;
                final isExplored = _explored.contains(card.symbol);
                return InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _tapCard(card),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? card.color.withAlpha(28)
                          : isExplored
                              ? MaakGamesTheme.successBg
                              : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isSelected
                            ? card.color
                            : isExplored
                                ? MaakGamesTheme.success.withAlpha(120)
                                : MaakGamesTheme.border,
                        width: isSelected ? 2.5 : 1.5,
                      ),
                    ),
                    child: Stack(
                      children: [
                        if (isExplored)
                          const Positioned(
                            top: 6,
                            left: 6,
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: MaakGamesTheme.success,
                            ),
                          ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                card.symbol,
                                style: MaakGamesTheme.heading(size: 32, color: card.color),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                card.name,
                                style: MaakGamesTheme.body(size: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: selected ? MaakGamesTheme.primary : MaakGamesTheme.secondary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? Colors.white : MaakGamesTheme.primary, size: 22),
            const SizedBox(width: 6),
            Text(
              label,
              style: MaakGamesTheme.heading(
                size: 15,
                color: selected ? Colors.white : MaakGamesTheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
