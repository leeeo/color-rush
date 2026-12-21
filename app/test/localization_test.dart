import 'package:colorrush/core/prefs.dart';
import 'package:colorrush/core/strings.dart';
import 'package:colorrush/game/game_logic.dart';
import 'package:colorrush/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
  });

  const expected = {
    'ko': ['빨강', '파랑', '초록', '노랑', '보라', '주황'],
    'en': ['RED', 'BLUE', 'GREEN', 'YELLOW', 'PURPLE', 'ORANGE'],
    'ja': ['赤', '青', '緑', '黄色', '紫', 'オレンジ'],
  };
  for (final MapEntry(key: code, value: names) in expected.entries) {
    test(
      '$code words represent six unique colors and preserve round decisions',
      () {
        final s = lookupAppLocalizations(Locale(code));
        final words = GameColor.values.map(s.colorName).toList();
        expect(words, names);
        expect(words.toSet().length, GameColor.values.length);
        final logic = GameLogic();
        for (final word in GameColor.values) {
          for (final ink in GameColor.values) {
            final round = StroopRound(word: word, ink: ink);
            expect(s.colorName(word) == s.colorName(ink), round.isMatch);
            expect(
              logic.isAnswerCorrect(round, answeredMatch: false),
              word != ink,
            );
            expect(
              logic.isAnswerCorrect(round, answeredMatch: true),
              word == ink,
            );
          }
        }
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets('$code $brightness at 390px with the unchanged first timer', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        tester.platformDispatcher.localesTestValue = [Locale(code)];
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        final s = lookupAppLocalizations(Locale(code));
        await tester.pumpWidget(const ColorRushApp());
        await tester.tap(find.byTooltip(s.howToPlay));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(TextButton, s.privacyPolicy),
          findsOneWidget,
        );
        await tester.tap(find.text(s.ok));
        await tester.pumpAndSettle();
        await tester.tap(find.text(s.play));
        await tester.pumpAndSettle();
        await tester.tap(find.text(s.tapToStart));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1999));
        expect(find.text(s.gameOver), findsNothing);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pumpAndSettle();
        expect(find.text(s.roundReview), findsOneWidget);
        expect(find.text(s.timeUp), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('unsupported language falls back to Korean; override persists', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'CA')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const ColorRushApp());
    expect(find.text('시작하기'), findsOneWidget);
    await tester.tap(find.byTooltip('설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('언어'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(find.text('設定'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('プレイ'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getString('language'), 'ja');

    await tester.pumpWidget(const SizedBox());
    await Prefs.init();
    await tester.pumpWidget(const ColorRushApp());
    expect(find.text('プレイ'), findsOneWidget);

    tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('言語'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('端末の言語'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('PLAY'), findsOneWidget);
    await prefs.reload();
    expect(prefs.getString('language'), isNull);
  });
}
