import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';

class SectionGameEntry {
  final String gameId;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final WidgetBuilder builder;

  const SectionGameEntry({
    required this.gameId,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.builder,
  });
}

/// Reusable standalone RTL section page displaying its games & earned stars.
class StandaloneSectionScreen extends StatelessWidget {
  final String title;
  final String goal;
  final IconData headerIcon;
  final Color headerBg;
  final Color accentColor;
  final List<SectionGameEntry> games;

  const StandaloneSectionScreen({
    super.key,
    required this.title,
    required this.goal,
    required this.headerIcon,
    required this.headerBg,
    required this.accentColor,
    required this.games,
  });

  @override
  Widget build(BuildContext context) {
    MaakGamesProgress.instance.ensureLoaded();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: MaakGamesTheme.background,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: MaakGamesProgress.instance,
            builder: (context, _) {
              final sectionStars = MaakGamesProgress.instance.sectionStars(
                games.map((g) => g.gameId).toList(),
              );
              final maxStars = games.length * 3;

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                      decoration: BoxDecoration(
                        color: headerBg,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(28),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => Navigator.of(context).pop(),
                                  child: const SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Icon(
                                      Icons.arrow_back_rounded,
                                      color: MaakGamesTheme.primary,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: MaakGamesTheme.starGold,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '$sectionStars / $maxStars',
                                      style: MaakGamesTheme.heading(
                                        size: 16,
                                        color: MaakGamesTheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Icon(headerIcon, color: accentColor, size: 36),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: MaakGamesTheme.heading(
                                        size: 21,
                                        color: MaakGamesTheme.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      goal,
                                      style: MaakGamesTheme.body(size: 14.5),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverList.separated(
                      itemCount: games.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final g = games[index];
                        final stars = MaakGamesProgress.instance.starsFor(g.gameId);

                        return InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: g.builder),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: MaakGamesTheme.calmCard(
                              color: Colors.white,
                              borderColor: g.color.withAlpha(80),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    color: g.color.withAlpha(24),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Icon(g.icon, color: g.color, size: 36),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        g.title,
                                        style: MaakGamesTheme.heading(size: 18),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        g.description,
                                        style: MaakGamesTheme.body(size: 14),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: List.generate(3, (i) {
                                          final earned = i < stars;
                                          return Icon(
                                            earned
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            size: 22,
                                            color: earned
                                                ? MaakGamesTheme.starGold
                                                : MaakGamesTheme.border,
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: MaakGamesTheme.primary,
                                  size: 40,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
