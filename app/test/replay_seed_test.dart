import 'dart:math';

import 'package:colorrush/game/game_logic.dart';
import 'package:colorrush/game/replay_seed.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
