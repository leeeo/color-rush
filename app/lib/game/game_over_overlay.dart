import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/strings.dart';
import '../monetization/ad_config.dart';
import 'game_logic.dart';

/// Dimmed panel shown over the game when a run ends.
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    super.key,
    required this.score,
    required this.best,
    required this.isNewBest,
    required this.failedRound,
    required this.canContinue,
    required this.onContinue,
    required this.onRetry,
    required this.onHome,
  });

  final int score;
  final int best;
  final bool isNewBest;
  final FailedRound failedRound;
  final bool canContinue;
  final VoidCallback onContinue;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ColoredBox(
      color: theme.scaffoldBackgroundColor.withValues(alpha: 0.85),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isNewBest ? s.newBest : s.gameOver,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: isNewBest ? colors.tertiary : colors.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '$score',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: colors.onSurface,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${s.best}  $best',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                _RoundReview(failedRound: failedRound, s: s),
                const SizedBox(height: 16),
                if (AdConfig.adsEnabled && canContinue) ...[
                  FilledButton.icon(
                    onPressed: onContinue,
                    icon: const Icon(Icons.play_circle_outline),
                    label: Text(s.continueWithAd),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                FilledButton.tonal(
                  onPressed: onRetry,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(s.retry),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: onHome,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onSurfaceVariant,
                  ),
                  child: Text(s.home),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundReview extends StatelessWidget {
  const _RoundReview({required this.failedRound, required this.s});

  final FailedRound failedRound;
  final S s;

  @override
  Widget build(BuildContext context) {
    final (:round, :chosenMatch, :correctMatch) = failedRound;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: DefaultTextStyle(
        style: TextStyle(color: colors.onSurface, fontSize: 14, height: 1.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.roundReview,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.colorName(round.word),
                  style: TextStyle(
                    color: AppColors.of(round.ink, theme.brightness),
                    fontWeight: FontWeight.w900,
                    fontSize: 26,
                  ),
                ),
                Text('${s.inkLabel}: ${s.colorName(round.ink)}'),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              chosenMatch == null
                  ? s.timeUp
                  : '${s.yourAnswer}: ${s.answerLabel(chosenMatch)}',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            Text(
              '${s.correctAnswer}: ${s.answerLabel(correctMatch)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(correctMatch ? s.matchReason : s.noMatchReason),
          ],
        ),
      ),
    );
  }
}
