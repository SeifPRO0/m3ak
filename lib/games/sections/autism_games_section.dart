import 'package:flutter/material.dart';
import '../maak_games_theme.dart';
import '../play/emotion_cards_game.dart';
import '../play/social_stories_game.dart';
import '../play/visual_schedule_game.dart';
import 'standalone_section_screen.dart';

/// قسم ذوو اضطراب طيف التوحد وأسرهم
class AutismGamesSection extends StatelessWidget {
  const AutismGamesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return StandaloneSectionScreen(
      title: 'ذوو اضطراب طيف التوحد وأسرهم',
      goal: 'تنظيم اليوم، التواصل البديل، وفهم المواقف الاجتماعية',
      headerIcon: Icons.extension_rounded,
      headerBg: MaakGamesTheme.autismBg,
      accentColor: MaakGamesTheme.autismAccent,
      games: [
        SectionGameEntry(
          gameId: 'visual_schedule',
          title: 'لعبة الجدول اليومي المصور',
          description: 'رتب بطاقات المهام اليومية من الاستيقاظ حتى النوم',
          icon: Icons.calendar_month_rounded,
          color: MaakGamesTheme.primary,
          builder: (_) => const VisualScheduleGame(),
        ),
        SectionGameEntry(
          gameId: 'emotion_cards',
          title: 'لعبة بطاقات المشاعر والتعبير',
          description: 'طابق الوجوه المعبرة بالكلمة والموقف المناسب لها',
          icon: Icons.sentiment_satisfied_alt_rounded,
          color: const Color(0xFF2E7D6B),
          builder: (_) => const EmotionCardsGame(),
        ),
        SectionGameEntry(
          gameId: 'social_stories',
          title: 'لعبة القصص الاجتماعية',
          description: 'مواقف حياتية من 3 خطوات لاختيار التصرف الصحيح',
          icon: Icons.auto_stories_rounded,
          color: const Color(0xFF8E6334),
          builder: (_) => const SocialStoriesGame(),
        ),
      ],
    );
  }
}
