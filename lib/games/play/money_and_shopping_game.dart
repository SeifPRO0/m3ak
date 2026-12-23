import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import '../widgets/game_shell.dart';

class _ShopItem {
  final String name;
  final int price;
  final IconData icon;
  final Color color;

  const _ShopItem({
    required this.name,
    required this.price,
    required this.icon,
    required this.color,
  });
}

/// لعبة الشراء والنقود المبسطة (الجنيه المصري)
class MoneyAndShoppingGame extends StatefulWidget {
  const MoneyAndShoppingGame({super.key});

  @override
  State<MoneyAndShoppingGame> createState() => _MoneyAndShoppingGameState();
}

class _MoneyAndShoppingGameState extends State<MoneyAndShoppingGame> {
  static const _gameId = 'money_and_shopping';

  static const List<_ShopItem> _items = [
    _ShopItem(name: 'زجاجة ماء', price: 5, icon: Icons.water_drop_rounded, color: Color(0xFF1A6A86)),
    _ShopItem(name: 'علبة عصير', price: 10, icon: Icons.local_drink_rounded, color: Color(0xFFD99528)),
    _ShopItem(name: 'قطعة خبز', price: 3, icon: Icons.bakery_dining_rounded, color: Color(0xFF8E6334)),
    _ShopItem(name: 'حقيبة فواكه', price: 12, icon: Icons.shopping_basket_rounded, color: Color(0xFF2E7D6B)),
  ];

  static const List<int> _denominations = [1, 2, 5, 10];

  int _round = 0;
  final List<int> _inserted = [];
  int _mistakes = 0;
  String? _message;
  bool _isPositive = true;
  bool _confetti = false;

  int get _total => _inserted.fold(0, (sum, v) => sum + v);

  @override
  void initState() {
    super.initState();
    Future.microtask(_speakRound);
  }

  void _reset() {
    setState(() {
      _round = 0;
      _inserted.clear();
      _mistakes = 0;
      _message = null;
      _isPositive = true;
      _confetti = false;
    });
    _speakRound();
  }

  void _speakRound() {
    final item = _items[_round];
    MaakGamesProgress.instance.speak('سعر ${item.name} هو ${item.price} جنيهات. اختر النقود المناسبة');
  }

  void _addCoin(int value) {
    setState(() {
      _inserted.add(value);
      _message = null;
      _confetti = false;
    });
    MaakGamesProgress.instance.speak('أضفت $value جنيه. المجموع الآن $_total');
  }

  void _removeLast() {
    if (_inserted.isEmpty) return;
    setState(() {
      _inserted.removeLast();
      _message = null;
    });
  }

  void _clearCoins() {
    setState(() {
      _inserted.clear();
      _message = null;
    });
  }

  void _pay() {
    final item = _items[_round];
    if (_total == item.price) {
      setState(() {
        _isPositive = true;
        _message = 'ممتاز! دفعت المبلغ الصحيح (${item.price} جنيه)';
        _confetti = true;
      });
      MaakGamesProgress.instance.speak('ممتاز! اشتريت ${item.name} بنجاح');

      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        if (_round + 1 < _items.length) {
          setState(() {
            _round++;
            _inserted.clear();
            _message = null;
            _confetti = false;
          });
          _speakRound();
        } else {
          final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);
          showGameCompleteDialog(
            context: context,
            gameId: _gameId,
            stars: stars,
            message: 'أحسنت! دفعت ثمن جميع المشتريات بشكل صحيح.',
            onReplay: _reset,
          );
        }
      });
    } else if (_total < item.price) {
      _mistakes++;
      final diff = item.price - _total;
      setState(() {
        _isPositive = false;
        _message = 'المبلغ أقل من السعر! ينقصك $diff جنيه.';
      });
      MaakGamesProgress.instance.speak('المبلغ أقل، أضف $diff جنيه');
    } else {
      _mistakes++;
      final diff = _total - item.price;
      setState(() {
        _isPositive = false;
        _message = 'المبلغ أكبر من السعر! يمكنك إزالة $diff جنيه.';
      });
      MaakGamesProgress.instance.speak('المبلغ أكبر من المطلوب، حاول تعديله');
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _items[_round];
    final progress = _round / _items.length;
    final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);

    return GameShell(
      title: 'الشراء والنقود المبسطة',
      subtitle: 'ادفع ثمن المنتج بدقة',
      progress: _total == item.price && _confetti ? (_round + 1) / _items.length : progress,
      stars: _round == _items.length - 1 && _confetti ? stars : (_round >= 2 ? 2 : (_round >= 1 ? 1 : 0)),
      showConfetti: _confetti,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Product card
            InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: _speakRound,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: MaakGamesTheme.calmCard(
                  color: MaakGamesTheme.accent,
                  borderColor: item.color.withAlpha(110),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: item.color.withAlpha(90), width: 2.5),
                      ),
                      child: Icon(item.icon, size: 48, color: item.color),
                    ),
                    const SizedBox(height: 12),
                    Text(item.name, style: MaakGamesTheme.heading(size: 24)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: MaakGamesTheme.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'السعر: ${item.price} جنيه',
                        style: MaakGamesTheme.heading(size: 20, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Current paid amount display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: MaakGamesTheme.calmCard(
                color: _total == item.price ? MaakGamesTheme.successBg : MaakGamesTheme.secondary,
                borderColor: _total == item.price ? MaakGamesTheme.success : MaakGamesTheme.border,
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_rounded, color: MaakGamesTheme.primary, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('المبلغ الذي اخترته:', style: MaakGamesTheme.body(size: 14)),
                        Text(
                          '$_total جنيه',
                          style: MaakGamesTheme.heading(
                            size: 24,
                            color: _total == item.price ? MaakGamesTheme.success : MaakGamesTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_inserted.isNotEmpty) ...[
                    IconButton(
                      onPressed: _removeLast,
                      tooltip: 'تراجع',
                      icon: const Icon(Icons.undo_rounded, color: MaakGamesTheme.primary, size: 28),
                    ),
                    IconButton(
                      onPressed: _clearCoins,
                      tooltip: 'مسح',
                      icon: const Icon(Icons.delete_outline_rounded, color: MaakGamesTheme.gentleError, size: 28),
                    ),
                  ],
                ],
              ),
            ),

            if (_message != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isPositive ? MaakGamesTheme.successBg : MaakGamesTheme.warningBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: MaakGamesTheme.body(
                    size: 15,
                    color: _isPositive ? MaakGamesTheme.success : MaakGamesTheme.textPrimary,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 18),
            Text(
              'اضغط على العملات لإضافتها:',
              style: MaakGamesTheme.heading(size: 17, color: MaakGamesTheme.primary),
            ),
            const SizedBox(height: 10),

            // Egyptian Pound coins/bills buttons
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.85,
              children: _denominations.map((val) {
                final isBill = val >= 5;
                final color = val == 10
                    ? const Color(0xFF0E4D64)
                    : val == 5
                        ? const Color(0xFF2E7D6B)
                        : val == 2
                            ? const Color(0xFF8E6334)
                            : const Color(0xFFD99528);

                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _addCoin(val),
                  child: Container(
                    decoration: BoxDecoration(
                      color: color.withAlpha(isBill ? 26 : 20),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color, width: 2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isBill ? Icons.payments_rounded : Icons.monetization_on_rounded,
                          color: color,
                          size: 30,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$val جنيه',
                          style: MaakGamesTheme.heading(size: 20, color: color),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            SizedBox(
              height: 60,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MaakGamesTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                onPressed: _pay,
                icon: const Icon(Icons.shopping_bag_rounded, size: 28),
                label: Text(
                  'ادفع الآن ($_total جنيه)',
                  style: MaakGamesTheme.heading(size: 19, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
