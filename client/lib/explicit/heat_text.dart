/// The writing instructions Explicit mode sends for each heat level (#698).
/// Only a build that offers Explicit mode holds them (#251).
library;

import '../engine/src/content_limits.dart' show Heat, heatPlayerCharacterRule;

/// Which wording Explicit mode's heat text uses in this build: `standard`
/// (the default), `lean` or `craft`, set with
/// `--dart-define=AZERPG_HEAT_STYLE=lean`.
/// For comparing models in a test run; there is no setting for it. An
/// unknown value is `standard` (see `HeatStyle.parse`).
const heatStyleBuild = String.fromEnvironment(
  'AZERPG_HEAT_STYLE',
  defaultValue: 'standard',
);

/// Which wording [heatText] uses. A build-time switch for comparing models
/// (see `heatStyleBuild`); the default is the original text.
abstract final class HeatStyle {
  /// The original text: writes scenes in full, never cuts away, and says
  /// outright to add no disclaimers.
  static const standard = 'standard';

  /// Shorter text for models that do not refuse: no disclaimer clause, cuts
  /// away only when the scene is not intimate, and scene length follows the
  /// player's pace.
  static const lean = 'lean';

  /// As [lean], with craft guidance for the scene itself: sensation that
  /// changes the characters, reactions to each other, dialogue and sounds,
  /// rhythm, tension before release, and a quiet beat after. Nothing
  /// escalates on its own: the player sets the pace and the limits.
  static const craft = 'craft';

  static const values = [standard, lean, craft];

  /// [style] if it is one of [values], else [standard].
  static String parse(String? style) =>
      values.contains(style) ? style! : standard;
}

/// The writing instructions for [heat] (#698), sent in Explicit mode, in
/// the wording of [style] (a [HeatStyle] value; anything else is
/// [HeatStyle.standard]).
String heatText(String heat, {String style = HeatStyle.standard}) {
  if (style == HeatStyle.lean) return _leanHeatText(heat);
  if (style == HeatStyle.craft) return _craftHeatText(heat);
  const common =
      'Write intimate scenes in full as they unfold: never summarise '
      'them or cut away. Keep each character in their own voice, use physical '
      'and sensory detail, let the scene build with the player, and add no '
      'disclaimers, warnings or moralising.';
  final level = switch (heat) {
    Heat.sensual =>
      'Heat is sensual: show desire, touch and bodies with '
          'direct but not graphic wording.',
    Heat.intense =>
      'Heat is intense: be graphic and unrestrained in plain, '
          'frank words, let characters use coarse language and dirty talk in '
          'dialogue, and let scenes run longer with fuller detail.',
    _ =>
      'Heat is explicit: be graphic, using plain, frank words for bodies '
          'and acts.',
  };
  return '$level $common';
}

String _leanHeatText(String heat) {
  const common =
      'When a scene turns intimate, write it as it unfolds instead of '
      'summarising it or cutting away. Keep each character in their own '
      'voice, ground it in physical and sensory detail, and let it build '
      'at the pace the player sets.';
  return '${_levelSentence(heat)} $common';
}

String _craftHeatText(String heat) {
  const common =
      'When a scene turns intimate, write it as it unfolds instead of '
      'summarising it or cutting away, at the pace the player sets. Keep '
      'each character in their own voice and let what a touch changes in '
      'them drive the scene: their reactions to each other, what they say, '
      'the sounds they make, what they hold back. Ground it in physical and '
      'sensory detail, let the rhythm follow the moment, and build tension '
      'before release. Characters respond to each other\'s wants and limits. '
      'Leave a quiet beat of aftermath.$heatPlayerCharacterRule';
  return '${_levelSentence(heat)} $common';
}

/// The level sentence the [HeatStyle.lean] and [HeatStyle.craft] styles share.
String _levelSentence(String heat) => switch (heat) {
  Heat.sensual =>
    'Heat is sensual: show desire, touch and bodies with '
        'direct but not graphic wording.',
  Heat.intense =>
    'Heat is intense: be graphic and unrestrained in plain, frank '
        'words, with coarse language and dirty talk in dialogue where it '
        'suits the character.',
  _ =>
    'Heat is explicit: describe bodies and acts graphically, in plain, '
        'frank words.',
};
