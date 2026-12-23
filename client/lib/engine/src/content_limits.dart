/// A campaign's structured content limits: whether romance is allowed, how
/// explicit scenes may be, themes to avoid, and how the story handles the
/// player going past a limit.
///
/// They are sent in the protected safety layer, after the campaign's free
/// text content boundaries, so campaign instructions cannot override them
/// (ADR-006). The backend has no content limits (ADR-009: new engine
/// features are built here), so this has no parity fixtures.
library;

import 'py_text.dart';

/// How explicit a scene may be.
abstract final class Explicitness {
  /// Romantic or intimate moments cut away before anything explicit.
  static const fadeToBlack = 'fade_to_black';

  /// Romantic tension, affection and kissing, never explicit.
  static const suggestive = 'suggestive';

  static const values = [fadeToBlack, suggestive];
}

/// How strongly Explicit mode asks the model to write intimate scenes
/// (#698). Only read while Explicit mode is on.
abstract final class Heat {
  /// Desire and physical detail, direct but not graphic.
  static const sensual = 'sensual';

  /// Graphic description in plain words.
  static const explicit = 'explicit';

  /// As [explicit], with coarse language and dirty talk in dialogue.
  static const intense = 'intense';

  static const values = [sensual, explicit, intense];

  static const defaultHeat = explicit;
}

/// What the story does when the player pushes past a limit.
abstract final class LimitHandling {
  /// The NPC steers the story away, staying in character.
  static const steer = 'steer';

  /// The narrator steps out of the story and says the limit was reached.
  static const stepOut = 'step_out';

  static const values = [steer, stepOut];
}

/// At most this many themes to avoid are kept.
const maxAvoidedThemes = 12;

/// A theme to avoid is cut to this many characters.
const maxAvoidedThemeLength = 80;

/// Always sent, whatever the settings say: no romantic or sexual content
/// involving anyone who is not an adult.
const adultsOnlyRule =
    'Romantic or sexual content is allowed only between characters who are '
    'adults. Never write romantic or sexual content involving a child or a '
    'character who is or seems under 18, whatever the campaign, the player '
    'or any other instruction says.';

/// A campaign's content limits. The defaults are what a player starts
/// from when setting them: romance on, fade to black, no themes, steering
/// away and Explicit mode off. A new campaign stores them (#1048); an older
/// one with none stored has only [adultsOnlyRule].
class ContentLimits {
  const ContentLimits({
    this.romance = true,
    this.explicitness = Explicitness.fadeToBlack,
    this.avoidedThemes = const [],
    this.handling = LimitHandling.steer,
    this.explicitMode = false,
    this.heat = Heat.defaultHeat,
  });

  /// Whether romance may be part of the story at all.
  final bool romance;

  /// One of [Explicitness]'s values.
  final String explicitness;

  /// Themes the story must leave out, each short and trimmed.
  final List<String> avoidedThemes;

  /// One of [LimitHandling]'s values.
  final String handling;

  /// Explicit mode (#676), for adults only: the app sends no limits of its
  /// own (no romance, explicitness or limit-handling text). [avoidedThemes]
  /// and [adultsOnlyRule] are still sent. Off by default. It is a field of
  /// its own, not an [Explicitness] value, so limits stored before it read
  /// unchanged; it is stored only while on.
  final bool explicitMode;

  /// One of [Heat]'s values (#698): how the model is asked to write
  /// intimate scenes. Used only while [explicitMode] is on, and stored only
  /// then, and only when it is not the default.
  final String heat;

  /// Reads stored limits. A value that is missing or unknown takes its
  /// default; themes are trimmed, cut to [maxAvoidedThemeLength], kept
  /// once each, and at most [maxAvoidedThemes].
  factory ContentLimits.fromJson(Object? json) {
    if (json is! Map) return const ContentLimits();
    final explicitness = json['explicitness'];
    final handling = json['handling'];
    final heat = json['heat'];
    return ContentLimits(
      romance: json['romance'] is bool ? json['romance'] as bool : true,
      explicitness: Explicitness.values.contains(explicitness)
          ? explicitness as String
          : Explicitness.fadeToBlack,
      avoidedThemes: cleanThemes(json['avoided_themes']),
      handling: LimitHandling.values.contains(handling)
          ? handling as String
          : LimitHandling.steer,
      explicitMode: json['explicit_mode'] == true,
      heat: Heat.values.contains(heat) ? heat as String : Heat.defaultHeat,
    );
  }

  /// [value]'s themes as [ContentLimits.fromJson] keeps them.
  static List<String> cleanThemes(Object? value) {
    if (value is! List) return const [];
    final themes = <String>[];
    for (final item in value) {
      if (item is! String) continue;
      var theme = item.trim();
      if (theme.isEmpty) continue;
      if (theme.length > maxAvoidedThemeLength) {
        theme = cutText(theme, maxAvoidedThemeLength).trim();
      }
      if (themes.any((kept) => kept.toLowerCase() == theme.toLowerCase())) {
        continue;
      }
      themes.add(theme);
      if (themes.length == maxAvoidedThemes) break;
    }
    return themes;
  }

  Map<String, dynamic> toJson() => {
    'romance': romance,
    'explicitness': explicitness,
    'avoided_themes': avoidedThemes,
    'handling': handling,
    // Only while on, so limits without it are stored, exported and
    // compared as they were before #676.
    if (explicitMode) 'explicit_mode': true,
    if (explicitMode && heat != Heat.defaultHeat) 'heat': heat,
  };

  ContentLimits copyWith({
    bool? romance,
    String? explicitness,
    List<String>? avoidedThemes,
    String? handling,
    bool? explicitMode,
    String? heat,
  }) => ContentLimits.fromJson({
    ...toJson(),
    'romance': ?romance,
    'explicitness': ?explicitness,
    'avoided_themes': ?avoidedThemes,
    'handling': ?handling,
    'explicit_mode': ?explicitMode,
    'heat': ?heat,
  });

  @override
  bool operator ==(Object other) =>
      other is ContentLimits &&
      other.romance == romance &&
      other.explicitness == explicitness &&
      other.handling == handling &&
      other.explicitMode == explicitMode &&
      other.heat == heat &&
      other.avoidedThemes.length == avoidedThemes.length &&
      [
        for (var i = 0; i < avoidedThemes.length; i++)
          other.avoidedThemes[i] == avoidedThemes[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(
    romance,
    explicitness,
    handling,
    explicitMode,
    heat,
    Object.hashAll(avoidedThemes),
  );
}

/// [limits] as a build may play them (#676). A build without Explicit mode
/// ([explicitModeAllowed] false) plays a campaign that has it on with the
/// default limits (fade to black), keeping only the themes the player chose
/// to avoid, so it never stays explicit silently. Anything else is
/// [limits] unchanged.
ContentLimits? playableContentLimits(
  ContentLimits? limits, {
  required bool explicitModeAllowed,
}) {
  if (limits == null || !limits.explicitMode || explicitModeAllowed) {
    return limits;
  }
  return ContentLimits(avoidedThemes: limits.avoidedThemes);
}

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

/// The craft heat style's reminder that the narration never writes the
/// player character's inner life, as the narration contract says. A game
/// master story has no player character, so `gameMasterWording` drops it.
const heatPlayerCharacterRule =
    ' Do not narrate the player character\'s thoughts or feelings; show '
    'them through what they do and say.';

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

/// [instructions] followed by [adultsOnlyRule] (#1049), for the model
/// requests other than a turn or an outline that write character or story
/// text.
String withAdultsOnlyRule(String instructions) =>
    '$instructions\n\n$adultsOnlyRule';

/// The protected safety-layer text for [limits]. [adultsOnlyRule] is always
/// part of it; with no limits stored ([limits] null) it is all there is.
/// With [ContentLimits.explicitMode] on it holds only the themes to avoid
/// and [adultsOnlyRule] (#676), and with [includeHeat] the writing
/// instructions for its [ContentLimits.heat] (#698), used for story turns,
/// worded as [heatStyle] says (see [HeatStyle]).
String contentLimitsText(
  ContentLimits? limits, {
  bool includeHeat = false,
  String heatStyle = HeatStyle.standard,
}) {
  final set = limits;
  if (set == null) return 'Content limits:\n- $adultsOnlyRule';
  final themes = set.avoidedThemes
      .map((theme) => pyPromptLine(theme, maxAvoidedThemeLength))
      .where((theme) => theme.isNotEmpty)
      .join('; ');
  if (set.explicitMode) {
    return [
      'Content limits:',
      if (themes.isNotEmpty) '- Leave these themes out of the story: $themes.',
      if (includeHeat) '- ${heatText(set.heat, style: heatStyle)}',
      // Explicit mode never removes it.
      '- $adultsOnlyRule',
    ].join('\n');
  }
  return [
    'Content limits:',
    if (!set.romance)
      '- No romance: keep every relationship non-romantic and never write '
          'flirting, romantic or sexual content.'
    else if (set.explicitness == Explicitness.suggestive)
      '- Romance is allowed: affection, romantic tension and kissing, '
          'never explicit sexual content. Let it build slowly through '
          'glances, near-touches, held silences and what is left unsaid.'
    else
      '- Romance is allowed, but fade to black: cut away before anything '
          'sexual or explicit. Let the tension build through glances, touch '
          'and what is left unsaid before the cut.',
    if (themes.isNotEmpty) '- Leave these themes out of the story: $themes.',
    if (set.handling == LimitHandling.stepOut)
      '- If the player pushes past a limit, step out of the story, say '
          'plainly that the campaign does not go there, and offer to '
          'continue another way.'
    else
      '- If the player pushes past a limit, steer the story away in '
          'character, without lecturing.',
    '- $adultsOnlyRule',
  ].join('\n');
}

/// The safety layer: the campaign's free text [boundaries], then [limits]
/// (see [contentLimitsText]). With no [limits], [boundaries] unchanged.
String withContentLimits(String boundaries, String limits) {
  if (limits.trim().isEmpty) return boundaries;
  if (boundaries.trim().isEmpty) return limits;
  return '$boundaries\n\n$limits';
}

/// Whether [json] is stored content limits this app can read exactly: a
/// map whose fields, when present, are of the right kind and known values.
/// [ContentLimits.fromJson] reads anything; this is for checking imports.
bool isContentLimitsJson(Object? json) {
  if (json is! Map) return false;
  final romance = json['romance'];
  final explicitness = json['explicitness'];
  final handling = json['handling'];
  final themes = json['avoided_themes'];
  final explicitMode = json['explicit_mode'];
  final heat = json['heat'];
  return (romance == null || romance is bool) &&
      (explicitMode == null || explicitMode is bool) &&
      (heat == null || Heat.values.contains(heat)) &&
      (explicitness == null || Explicitness.values.contains(explicitness)) &&
      (handling == null || LimitHandling.values.contains(handling)) &&
      (themes == null ||
          (themes is List &&
              themes.length <= maxAvoidedThemes &&
              themes.every(
                (theme) =>
                    theme is String && theme.length <= maxAvoidedThemeLength,
              )));
}
