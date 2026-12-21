import 'dart:math';

import 'package:colorrush/core/prefs.dart';
import 'package:colorrush/core/strings.dart';
import 'package:colorrush/game/game_logic.dart';
import 'package:colorrush/game/game_over_overlay.dart';
import 'package:colorrush/game/game_screen.dart';
import 'package:colorrush/game/replay_seed.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('same debug seed replays the same words, inks and answers', () {
    final seed = debugReplaySeed(value: '42');
    expect(seed, 42);
    final left = GameLogic(random: Random(seed));
    final right = GameLogic(random: Random(seed));
    for (var i = 0; i < 32; i++) {
      final a = left.nextRound();
      final b = right.nextRound();
      expect((a.word, a.ink, a.isMatch), (b.word, b.ink, b.isMatch));
    }
  });

  test('non-debug builds ignore a valid compile-time seed', () {
    expect(debugReplaySeed(isDebug: false, value: '42'), isNull);
  });

  test('debug works normally without a valid seed', () {
    expect(debugReplaySeed(value: ''), isNull);
    expect(debugReplaySeed(value: 'invalid'), isNull);
  });

  test('different seeds yield different sequences', () {
    List<(GameColor, GameColor)> rounds(int seed) {
      final logic = GameLogic(random: Random(seed));
      return List.generate(16, (_) {
        final round = logic.nextRound();
        return (round.word, round.ink);
      });
    }

    expect(rounds(980), isNot(rounds(42)));
  });

  testWidgets('replaying tap steps reproduces score and wrong answer', (
    tester,
  ) async {
    const locale = Locale('ko');
    final s = lookupAppLocalizations(locale);
    const inputs = [false, true, true];
    for (var replay = 0; replay < 2; replay++) {
      SharedPreferences.setMockInitialValues({});
      await Prefs.init();
      final seed = debugReplaySeed(value: '980');
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(replay),
          locale: locale,
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: GameScreen(logic: GameLogic(random: Random(seed))),
        ),
      );
      await tester.tap(find.text(s.tapToStart));
      await tester.pump();
      for (final input in inputs) {
        await tester.tap(find.text(s.answerLabel(input)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      final result = tester.widget<GameOverOverlay>(
        find.byType(GameOverOverlay),
      );
      expect(result.score, 2);
      expect(result.failedRound.round.word, GameColor.purple);
      expect(result.failedRound.round.ink, GameColor.orange);
      expect(result.failedRound.correctMatch, isFalse);
      expect(result.failedRound.chosenMatch, isTrue);
    }
  });
}
