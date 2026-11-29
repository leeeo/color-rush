import 'package:colorrush/core/app_colors.dart';
import 'package:colorrush/core/prefs.dart';
import 'package:colorrush/core/strings.dart';
import 'package:colorrush/game/game_logic.dart';
import 'package:colorrush/game/game_over_overlay.dart';
import 'package:colorrush/game/game_screen.dart';
import 'package:colorrush/monetization/ad_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const s = S.ko;
  const match = StroopRound(word: GameColor.red, ink: GameColor.red);
  const mismatch = StroopRound(word: GameColor.blue, ink: GameColor.orange);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
  });

  for (final (round, expectedMatch) in [(match, true), (mismatch, false)]) {
    for (final timeout in [false, true]) {
      testWidgets('review: match=$expectedMatch, timeout=$timeout', (
        tester,
      ) async {
        setPhoneSize(tester);
        final logic = _RoundSequence([match, round, mismatch]);
        await tester.pumpWidget(testApp(GameScreen(logic: logic)));
        await tester.tap(find.text(s.tapToStart));
        await tester.pump();
        await tester.tap(find.text(s.match));
        await tester.pump();
        final inPlay = tester.widget<Text>(find.text(s.colorName(round.word)));
        final chosenMatch = !expectedMatch;

        if (timeout) {
          await tester.pump(
            Duration(milliseconds: logic.timeLimitMsForScore(1)),
          );
        } else {
          await tester.tap(find.text(s.answerLabel(chosenMatch)));
        }
        await tester.pumpAndSettle();

        final overlay = find.byType(GameOverOverlay);
        Finder reviewText(String text) =>
            find.descendant(of: overlay, matching: find.text(text));
        final shownWord = tester.widget<Text>(reviewText(inPlay.data!));
        expect(shownWord.style!.color, inPlay.style!.color);
        expect(shownWord.style!.color, AppColors.of(round.ink));
        expect(
          reviewText('${s.inkLabel}: ${s.colorName(round.ink)}'),
          findsOneWidget,
        );
        expect(reviewText(s.timeUp), timeout ? findsOneWidget : findsNothing);
        expect(
          find.descendant(
            of: overlay,
            matching: find.textContaining(s.yourAnswer),
          ),
          timeout ? findsNothing : findsOneWidget,
        );
        if (!timeout) {
          expect(
            reviewText('${s.yourAnswer}: ${s.answerLabel(chosenMatch)}'),
            findsOneWidget,
          );
        }
        final correctMatch = logic.isAnswerCorrect(round, answeredMatch: true);
        expect(correctMatch, expectedMatch);
        expect(
          reviewText('${s.correctAnswer}: ${s.answerLabel(correctMatch)}'),
          findsOneWidget,
        );
        expect(
          reviewText(expectedMatch ? s.matchReason : s.noMatchReason),
          findsOneWidget,
        );
        expect(reviewText('1'), findsOneWidget);
        expect(find.text(s.retry).hitTestable(), findsOneWidget);
        expect(find.text(s.home).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text(s.retry));
        await tester.pump();
        expect(overlay, findsNothing);
        expect(find.text(s.colorName(mismatch.word)), findsOneWidget);
      });
    }
  }

  testWidgets('actions fit at 360 x 640 with rewarded continue available', (
    tester,
  ) async {
    setPhoneSize(tester);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: SafeArea(
            child: GameOverOverlay(
              score: 1,
              best: 1,
              isNewBest: true,
              failedRound: (
                round: mismatch,
                chosenMatch: true,
                correctMatch: false,
              ),
              canContinue: true,
              onContinue: () {},
              onRetry: () {},
              onHome: () {},
            ),
          ),
        ),
      ),
    );
    for (final label in [
      if (AdConfig.adsEnabled) s.continueWithAd,
      s.retry,
      s.home,
    ]) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (widget) => widget is FilledButton || widget is TextButton,
        ),
      );
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    }
    expect(tester.takeException(), isNull);
  });
}

Widget testApp(Widget child) => MaterialApp(
  theme: ThemeData.dark(useMaterial3: true),
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  supportedLocales: const [Locale('ko')],
  home: child,
);

void setPhoneSize(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 640);
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.reset);
}

class _RoundSequence extends GameLogic {
  _RoundSequence(Iterable<StroopRound> rounds) : _rounds = rounds.iterator;

  final Iterator<StroopRound> _rounds;

  @override
  StroopRound nextRound() {
    if (!_rounds.moveNext()) throw StateError('Unexpected extra round');
    return _rounds.current;
  }
}
