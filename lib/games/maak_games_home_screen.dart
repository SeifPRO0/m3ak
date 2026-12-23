import 'package:flutter/material.dart';
import 'maak_games_progress.dart';
import 'maak_games_theme.dart';
import 'sections/autism_games_section.dart';
import 'sections/down_syndrome_games_section.dart';
import 'sections/intellectual_disability_games_section.dart';

/// Main hub screen for "معاك (Ma'ak)" with 3 large clear section cards.
class MaakGamesHomeScreen extends StatelessWidget {
  const MaakGamesHomeScreen({super.key});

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
              final progress = MaakGamesProgress.instance;

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // Calm Primary Header
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                      decoration: const BoxDecoration(
                        color: MaakGamesTheme.primary,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(30),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Material(
                                color: Colors.white.withAlpha(32),
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => Navigator.of(context).pop(),
                                  child: const SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Icon(
                                      Icons.arrow_back_rounded,
                                      color: Colors.white,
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
                                      '${progress.totalStars} / 27 نجمة',
                                      style: MaakGamesTheme.heading(
                                        size: 15,
                                        color: MaakGamesTheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'ألعاب معاك (Ma\'ak)',
                            style: MaakGamesTheme.heading(
                              size: 26,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'اختر القسم المناسب للبدء في الأنشطة والألعاب التفاعلية الهادئة',
                            style: MaakGamesTheme.body(
                              size: 15,
                              color: Colors.white.withAlpha(220),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 3 Large Clear Section Cards
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _SectionHomeCard(
                          title: 'ذوو اضطراب طيف التوحد وأسرهم',
                          subtitle: 'تنظيم اليوم، التواصل البديل، وفهم المواقف الاجتماعية',
                          gamesCountText: '3 ألعاب تفاعلية',
                          stars: progress.sectionStars([
                            'visual_schedule',
                            'emotion_cards',
                            'social_stories',
                          ]),
                          icon: Icons.extension_rounded,
                          bgColor: MaakGamesTheme.autismBg,
                          accentColor: MaakGamesTheme.autismAccent,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AutismGamesSection(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _SectionHomeCard(
                          title: 'ذوو متلازمة داون',
                          subtitle: 'التعلم باللعب والتكرار البصري بمحتوى مبسط ومحفز',
                          gamesCountText: '3 ألعاب تفاعلية',
                          stars: progress.sectionStars([
                            'shapes_and_colors',
                            'talking_numbers_letters',
                            'daily_life_skills',
                          ]),
                          icon: Icons.favorite_rounded,
                          bgColor: MaakGamesTheme.downBg,
                          accentColor: MaakGamesTheme.downAccent,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const DownSyndromeGamesSection(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _SectionHomeCard(
                          title: 'ذوو الإعاقة الذهنية البسيطة',
                          subtitle: 'بناء الاستقلالية في الحياة اليومية عبر التعلم التدريجي',
                          gamesCountText: '3 ألعاب تفاعلية',
                          stars: progress.sectionStars([
                            'money_and_shopping',
                            'transportation_trip',
                            'memory_match',
                          ]),
                          icon: Icons.lightbulb_rounded,
                          bgColor: MaakGamesTheme.intellectualBg,
                          accentColor: MaakGamesTheme.intellectualAccent,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const IntellectualDisabilityGamesSection(),
                            ),
                          ),
                        ),
                      ]),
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

class _SectionHomeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String gamesCountText;
  final int stars;
  final IconData icon;
  final Color bgColor;
  final Color accentColor;
  final VoidCallback onTap;

  const _SectionHomeCard({
    required this.title,
    required this.subtitle,
    required this.gamesCountText,
    required this.stars,
    required this.icon,
    required this.bgColor,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: accentColor.withAlpha(70), width: 1.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(icon, size: 40, color: accentColor),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: MaakGamesTheme.heading(
                          size: 20,
                          color: MaakGamesTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        gamesCountText,
                        style: MaakGamesTheme.body(
                          size: 13.5,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              subtitle,
              style: MaakGamesTheme.body(
                size: 15,
                color: MaakGamesTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: MaakGamesTheme.starGold,
                        size: 20,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$stars / 9',
                        style: MaakGamesTheme.heading(
                          size: 14,
                          color: MaakGamesTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: MaakGamesTheme.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ابدأ الآن',
                        style: MaakGamesTheme.heading(
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
