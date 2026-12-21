import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/haptics.dart';
import '../core/play_review.dart';
import '../core/prefs.dart';
import '../core/strings.dart';
import '../monetization/ads_manager.dart';
import 'game_logic.dart';
import 'game_over_overlay.dart';
import 'replay_seed.dart';

enum _Phase { ready, playing, dead }

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.logic});

  final GameLogic? logic;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final GameLogic _logic =
      widget.logic ?? GameLogic(random: _debugRandom());

  Random? _debugRandom() {
    final seed = debugReplaySeed();
    return seed == null ? null : Random(seed);
  }

  late final AnimationController _timer;

  _Phase _phase = _Phase.ready;
  FailedRound? _failedRound;
  StroopRound _round = const StroopRound(
    word: GameColor.red,
    ink: GameColor.red,
  );
  int _score = 0;
  bool _continueUsed = false;
  bool _isNewBest = false;
  bool _adInProgress = false;

  @override
  void initState() {
    super.initState();
    _timer =
        AnimationController(
          vsync: this,
          duration: Duration(milliseconds: GameLogic.baseTimeMs),
          animationBehavior: AnimationBehavior.preserve,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && _phase == _Phase.playing) {
            _die(chosenMatch: null);
          }
        });
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  void _start() {
    if (_phase == _Phase.playing) return;
    hapticTap();
    setState(() {
      _phase = _Phase.playing;
      _score = 0;
      _continueUsed = false;
      _isNewBest = false;
    });
    _nextRound();
  }

  void _nextRound() {
    setState(() {
      _failedRound = null;
      _round = _logic.nextRound();
    });
    _timer.duration = Duration(
      milliseconds: _logic.timeLimitMsForScore(_score),
    );
    _timer.forward(from: 0);
  }

  void _answer({required bool answeredMatch}) {
    if (_phase != _Phase.playing) return;
    _timer.stop();
    if (_logic.isAnswerCorrect(_round, answeredMatch: answeredMatch)) {
      hapticTap();
      unawaited(PlayReview.completedRound());
      setState(() => _score++);
      _nextRound();
    } else {
      _die(chosenMatch: answeredMatch);
    }
  }

  void _die({required bool? chosenMatch}) {
    _timer.stop();
    hapticFail();
    final wasBest = _score > 0 && _score > Prefs.highScore;
    if (wasBest) Prefs.highScore = _score;
    Prefs.gameOverCount = Prefs.gameOverCount + 1;
    setState(() {
      _failedRound = (
        round: _round,
        chosenMatch: chosenMatch,
        correctMatch: _logic.correctAnswer(_round),
      );
      _isNewBest = wasBest;
      _phase = _Phase.dead;
    });
  }

  Future<void> _continueWithAd() async {
    if (_adInProgress) return;
    _adInProgress = true;
    final earned = await AdsManager.instance.showRewarded(
      onReward: () {
        if (!mounted) return;
        setState(() {
          _continueUsed = true;
          _phase = _Phase.playing;
        });
        _nextRound();
      },
    );
    _adInProgress = false;
    if (!earned && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).adNotReady)));
    }
  }

  Future<void> _exit({required bool retry}) async {
    if (_adInProgress) return;
    _adInProgress = true;
    await AdsManager.instance.maybeShowInterstitialOnGameExit();
    _adInProgress = false;
    if (!mounted) return;
    if (retry) {
      setState(() => _phase = _Phase.ready);
      _start();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final round = _round;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                _Header(score: _score, best: Prefs.highScore, s: s),
                _TimerBar(timer: _timer, active: _phase == _Phase.playing),
                Expanded(
                  child: _phase == _Phase.ready
                      ? _ReadyView(label: s.tapToStart, onTap: _start)
                      : _WordView(round: round, s: s),
                ),
                _AnswerButtons(
                  key: ObjectKey(round),
                  enabled: _phase == _Phase.playing,
                  matchLabel: s.match,
                  noMatchLabel: s.noMatch,
                  onAnswer: (m) {
                    if (identical(round, _round)) _answer(answeredMatch: m);
                  },
                ),
              ],
            ),
            if (_failedRound case final failedRound?)
              ListenableBuilder(
                listenable: AdsManager.instance,
                builder: (context, _) => GameOverOverlay(
                  score: _score,
                  best: Prefs.highScore,
                  isNewBest: _isNewBest,
                  failedRound: failedRound,
                  canContinue:
                      !_continueUsed && AdsManager.instance.isRewardedReady,
                  onContinue: _continueWithAd,
                  onRetry: () => _exit(retry: true),
                  onHome: () => _exit(retry: false),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.score, required this.best, required this.s});

  final int score;
  final int best;
  final S s;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${s.best} $best',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
          ),
          Text(
            '$score',
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          const Expanded(child: SizedBox()),
        ],
      ),
    );
  }
}

class _TimerBar extends StatelessWidget {
  const _TimerBar({required this.timer, required this.active});

  final AnimationController timer;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 8,
          child: AnimatedBuilder(
            animation: timer,
            builder: (context, _) {
              final remaining = active ? (1 - timer.value) : 1.0;
              return Stack(
                children: [
                  Container(color: colors.surface),
                  FractionallySizedBox(
                    widthFactor: remaining,
                    heightFactor: 1,
                    child: ColoredBox(
                      color: Color.lerp(
                        colors.error,
                        colors.primary,
                        remaining,
                      )!,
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

class _ReadyView extends StatelessWidget {
  const _ReadyView({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }
}

class _WordView extends StatelessWidget {
  const _WordView({required this.round, required this.s});

  final StroopRound round;
  final S s;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TweenAnimationBuilder<double>(
        key: ObjectKey(round),
        tween: Tween(begin: 0.7, end: 1),
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              s.colorName(round.word),
              maxLines: 1,
              style: TextStyle(
                color: AppColors.of(round.ink, Theme.of(context).brightness),
                fontSize: 68,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerButtons extends StatelessWidget {
  const _AnswerButtons({
    super.key,
    required this.enabled,
    required this.matchLabel,
    required this.noMatchLabel,
    required this.onAnswer,
  });

  final bool enabled;
  final String matchLabel;
  final String noMatchLabel;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: _AnswerButton(
              icon: Icons.close_rounded,
              label: noMatchLabel,
              color: colors.error,
              onTap: enabled ? () => onAnswer(false) : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _AnswerButton(
              icon: Icons.check_rounded,
              label: matchLabel,
              color: colors.primary,
              onTap: enabled ? () => onAnswer(true) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 44),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
