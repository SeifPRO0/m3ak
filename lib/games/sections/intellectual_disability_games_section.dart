import 'package:flutter/material.dart';
import '../maak_games_theme.dart';
import '../play/memory_match_game.dart';
import '../play/money_and_shopping_game.dart';
import '../play/transportation_trip_game.dart';
import 'standalone_section_screen.dart';

/// قسم ذوو الإعاقة الذهنية البسيطة
class IntellectualDisabilityGamesSection extends StatelessWidget {
  const IntellectualDisabilityGamesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return StandaloneSectionScreen(
      title: 'ذوو الإعاقة الذهنية البسيطة',
      goal: 'بناء الاستقلالية في الحياة اليومية عبر التعلم التدريجي',
      headerIcon: Icons.lightbulb_rounded,
      headerBg: MaakGamesTheme.intellectualBg,
      accentColor: MaakGamesTheme.intellectualAccent,
      games: [
        SectionGameEntry(
          gameId: 'money_and_shopping',
          title: 'لعبة الشراء والنقود المبسطة',
          description: 'اختر العملات المناسبة لدفع ثمن المنتجات في المتجر',
          icon: Icons.shopping_cart_rounded,
          color: const Color(0xFF2E7D6B),
          builder: (_) => const MoneyAndShoppingGame(),
        ),
        SectionGameEntry(
          gameId: 'transportation_trip',
          title: 'لعبة رحلة المواصلات',
          description: 'اتبع إشارات المرور (قف، امشِ) واركب الحافلة بأمان',
          icon: Icons.directions_bus_rounded,
          color: MaakGamesTheme.primary,
          builder: (_) => const TransportationTripGame(),
        ),
        SectionGameEntry(
          gameId: 'memory_match',
          title: 'لعبة الذاكرة والانتباه',
          description: 'اقلب البطاقات المتشابهة بمستويات 4 أو 6 أو 8 بطاقات',
          icon: Icons.grid_view_rounded,
          color: const Color(0xFF8E6334),
          builder: (_) => const MemoryMatchGame(),
        ),
      ],
    );
  }
}
