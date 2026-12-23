import 'package:flutter/material.dart';
import '../maak_games_progress.dart';
import '../maak_games_theme.dart';
import 'confetti_overlay.dart';

/// Shared accessible RTL game shell with:
/// - Large clear back button & title
/// - Audio (TTS) toggle button
/// - Calm Progress Bar
/// - Star rewards indicator (up to 3 stars)
/// - Optional calm confetti overlay
class GameShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double progress; // 0.0 .. 1.0
  final int stars; // 0 .. 3
  final bool showConfetti;
  final Widget child;
  final List<Widget>? extraActions;

  const GameShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.progress,
    required this.stars,
    this.showConfetti = false,
    required this.child,
    this.extraActions,
  });

  @override
  Widget build(BuildContext context) {
    final safeProgress = progress.clamp(0.0, 1.0);
    final safeStars = stars.clamp(0, 3);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: MaakGamesTheme.background,
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  // Top Header
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    decoration: const BoxDecoration(
                      color: MaakGamesTheme.secondary,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(26),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            // Large back button
                            Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  MaakGamesProgress.instance.stopSpeaking();
                                  Navigator.of(context).pop();
                                },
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: MaakGamesTheme.heading(
                                      size: 19,
                                      color: MaakGamesTheme.primary,
                                    ),
                                  ),
                                  if (subtitle != null)
                                    Text(
                                      subtitle!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: MaakGamesTheme.body(
                                        size: 13,
                                        color: MaakGamesTheme.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            ...?extraActions,
                            const SizedBox(width: 6),
                            AnimatedBuilder(
                              animation: MaakGamesProgress.instance,
                              builder: (context, _) {
                                final on = MaakGamesProgress.instance.soundEnabled;
                                return Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => MaakGamesProgress.instance.toggleSound(),
                                    child: SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Icon(
                                        on
                                            ? Icons.volume_up_rounded
                                            : Icons.volume_off_rounded,
                                        color: on
                                            ? MaakGamesTheme.primary
                                            : MaakGamesTheme.textSecondary,
                                        size: 26,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Progress bar + Stars row
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: safeProgress,
                                  minHeight: 14,
                                  backgroundColor: Colors.white,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    MaakGamesTheme.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(3, (i) {
                                  final earned = i < safeStars;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                                    child: Icon(
                                      earned
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 22,
                                      color: earned
                                          ? MaakGamesTheme.starGold
                                          : MaakGamesTheme.border,
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
            Positioned.fill(
              child: ConfettiOverlay(trigger: showConfetti),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows a calm, encouraging Arabic completion dialog with earned stars.
Future<void> showGameCompleteDialog({
  required BuildContext context,
  required String gameId,
  required int stars,
  required String message,
  required VoidCallback onReplay,
}) async {
  await MaakGamesProgress.instance.saveStars(gameId, stars);
  await MaakGamesProgress.instance.speak('أحسنت! $message');
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: const BoxDecoration(
                color: MaakGamesTheme.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 48,
                color: MaakGamesTheme.starGold,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'أحسنت! رائع جداً',
              style: MaakGamesTheme.heading(
                size: 23,
                color: MaakGamesTheme.primary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final earned = i < stars;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    earned ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 42,
                    color: earned
                        ? MaakGamesTheme.starGold
                        : MaakGamesTheme.border,
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: MaakGamesTheme.body(size: 16),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MaakGamesTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onReplay();
                },
                icon: const Icon(Icons.replay_rounded, size: 24),
                label: Text(
                  'العب مرة أخرى',
                  style: MaakGamesTheme.heading(size: 17, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: MaakGamesTheme.primary,
                  side: const BorderSide(color: MaakGamesTheme.primary, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
                },
                child: Text(
                  'العودة للألعاب',
                  style: MaakGamesTheme.heading(
                    size: 16,
                    color: MaakGamesTheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
