import '../game/game_logic.dart';
import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

typedef S = AppLocalizations;

extension GameStrings on S {
  String colorName(GameColor color) => switch (color) {
    GameColor.red => red,
    GameColor.blue => blue,
    GameColor.green => green,
    GameColor.yellow => yellow,
    GameColor.purple => purple,
    GameColor.orange => orange,
  };

  String answerLabel(bool matches) => matches ? match : noMatch;
}
