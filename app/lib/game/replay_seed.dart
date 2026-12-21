import 'package:flutter/foundation.dart';

/// A recording aid only. Profile and release builds keep unseeded rounds.
int? debugReplaySeed({
  bool isDebug = kDebugMode,
  String value = const String.fromEnvironment('CR_SEED'),
}) {
  return isDebug ? int.tryParse(value) : null;
}
