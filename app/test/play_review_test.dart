import 'package:colorrush/core/play_review.dart';
import 'package:colorrush/core/prefs.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.leeeo.colorrush/review');
  late int requests;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    requests = 0;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'requestReview');
      requests++;
      return null;
    });
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'waits for five completed rounds and a safe screen, then attempts once',
    () async {
      for (var i = 0; i < 4; i++) {
        await PlayReview.completedRound();
      }
      await PlayReview.requestOnce(isSafe: () => true);
      expect(requests, 0);
      await PlayReview.completedRound();
      await Prefs.init();
      await PlayReview.requestOnce(isSafe: () => false);
      expect(requests, 0);
      expect(Prefs.reviewAttempted, isFalse);

      await Future.wait([
        PlayReview.requestOnce(isSafe: () => true),
        PlayReview.requestOnce(isSafe: () => true),
      ]);
      await Prefs.init();
      await PlayReview.requestOnce(isSafe: () => true);
      expect(requests, 1);
      expect(Prefs.reviewAttempted, isTrue);
    },
  );
}
