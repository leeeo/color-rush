import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'prefs.dart';

abstract final class PlayReview {
  static const _minimumRounds = 5;
  static const _channel = MethodChannel('com.leeeo.colorrush/review');
  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get eligible =>
      _isAndroid &&
      Prefs.reviewCompletedRounds >= _minimumRounds &&
      !Prefs.reviewAttempted;

  static Future<void> completedRound() async {
    if (!_isAndroid || Prefs.reviewCompletedRounds >= _minimumRounds) return;
    try {
      await Prefs.setReviewCompletedRounds(Prefs.reviewCompletedRounds + 1);
    } on PlatformException {
      // Missing optional review state must not interfere with play.
    }
  }

  static Future<void> requestOnce({required bool Function() isSafe}) async {
    if (!eligible || !isSafe()) return;
    try {
      // Play can silently skip the dialog. Count the attempt, not impressions.
      if (await Prefs.markReviewAttempted() && isSafe()) {
        await _channel.invokeMethod<void>('requestReview');
      }
    } on PlatformException {
      // Do not retry or interrupt the app when Play is unavailable.
    } on MissingPluginException {
      // This app flavor does not have the Android bridge.
    }
  }
}
