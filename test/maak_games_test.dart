import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/games/maak_games_home_screen.dart';
import 'package:m3ak/games/maak_games_progress.dart';
import 'package:m3ak/games/play/daily_life_skills_game.dart';
import 'package:m3ak/games/play/emotion_cards_game.dart';
import 'package:m3ak/games/play/memory_match_game.dart';
import 'package:m3ak/games/play/money_and_shopping_game.dart';
import 'package:m3ak/games/play/shapes_and_colors_game.dart';
import 'package:m3ak/games/play/social_stories_game.dart';
import 'package:m3ak/games/play/talking_numbers_letters_game.dart';
import 'package:m3ak/games/play/transportation_trip_game.dart';
import 'package:m3ak/games/play/visual_schedule_game.dart';
import 'package:m3ak/games/sections/autism_games_section.dart';
import 'package:m3ak/games/sections/down_syndrome_games_section.dart';
import 'package:m3ak/games/sections/intellectual_disability_games_section.dart';

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  setUp(() {
    MaakGamesProgress.instance.soundEnabled = false;
  });

  testWidgets('MaakGamesHomeScreen shows 3 main section cards', (tester) async {
    await tester.pumpWidget(_wrap(const MaakGamesHomeScreen()));
    await tester.pump();

    expect(find.text('ذوو اضطراب طيف التوحد وأسرهم'), findsOneWidget);
    expect(find.text('ذوو متلازمة داون'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ذوو الإعاقة الذهنية البسيطة'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ذوو الإعاقة الذهنية البسيطة'), findsOneWidget);
  });

  testWidgets('Standalone section screens render their 3 games', (tester) async {
    await tester.pumpWidget(_wrap(const AutismGamesSection()));
    await tester.pump();
    expect(find.text('لعبة الجدول اليومي المصور'), findsOneWidget);
    expect(find.text('لعبة بطاقات المشاعر والتعبير'), findsOneWidget);
    expect(find.text('لعبة القصص الاجتماعية'), findsOneWidget);

    await tester.pumpWidget(_wrap(const DownSyndromeGamesSection()));
    await tester.pump();
    expect(find.text('لعبة مطابقة الأشكال والألوان'), findsOneWidget);
    expect(find.text('بازل الأرقام والحروف الناطقة'), findsOneWidget);
    expect(find.text('لعبة المهارات اليومية'), findsOneWidget);

    await tester.pumpWidget(_wrap(const IntellectualDisabilityGamesSection()));
    await tester.pump();
    expect(find.text('لعبة الشراء والنقود المبسطة'), findsOneWidget);
    expect(find.text('لعبة رحلة المواصلات'), findsOneWidget);
    expect(find.text('لعبة الذاكرة والانتباه'), findsOneWidget);
  });

  testWidgets('All 9 games render cleanly without overflow or exceptions', (tester) async {
    final games = <Widget>[
      const VisualScheduleGame(),
      const EmotionCardsGame(),
      const SocialStoriesGame(),
      const ShapesAndColorsGame(),
      const TalkingNumbersLettersGame(),
      const DailyLifeSkillsGame(),
      const MoneyAndShoppingGame(),
      const TransportationTripGame(),
      const MemoryMatchGame(),
    ];

    for (final game in games) {
      await tester.pumpWidget(_wrap(game));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    }
  });
}
