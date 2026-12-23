import 'package:flutter/material.dart';
import '../maak_games_theme.dart';
import '../play/daily_life_skills_game.dart';
import '../play/shapes_and_colors_game.dart';
import '../play/talking_numbers_letters_game.dart';
import 'standalone_section_screen.dart';

/// قسم ذوو متلازمة داون
class DownSyndromeGamesSection extends StatelessWidget {
  const DownSyndromeGamesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return StandaloneSectionScreen(
      title: 'ذوو متلازمة داون',
      goal: 'التعلم باللعب والتكرار البصري بمحتوى مبسط ومحفز',
      headerIcon: Icons.favorite_rounded,
      headerBg: MaakGamesTheme.downBg,
      accentColor: MaakGamesTheme.downAccent,
      games: [
        SectionGameEntry(
          gameId: 'shapes_and_colors',
          title: 'لعبة مطابقة الأشكال والألوان',
          description: 'طابق الأشكال الهندسية والألوان مع احتفالية لطيفة',
          icon: Icons.category_rounded,
          color: const Color(0xFFD99528),
          builder: (_) => const ShapesAndColorsGame(),
        ),
        SectionGameEntry(
          gameId: 'talking_numbers_letters',
          title: 'بازل الأرقام والحروف الناطقة',
          description: 'بطاقات تفاعلية ناطقة للحروف العربية والأرقام 1-10',
          icon: Icons.record_voice_over_rounded,
          color: MaakGamesTheme.primary,
          builder: (_) => const TalkingNumbersLettersGame(),
        ),
        SectionGameEntry(
          gameId: 'daily_life_skills',
          title: 'لعبة المهارات اليومية',
          description: 'تعلم غسل اليدين وارتداء الملابس خطوة بخطوة',
          icon: Icons.clean_hands_rounded,
          color: const Color(0xFF2E7D6B),
          builder: (_) => const DailyLifeSkillsGame(),
        ),
      ],
    );
  }
}
