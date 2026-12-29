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
import 'sexual_content.dart' show nonSexualRule;

/// Whether this build offers Explicit mode (#676). Set at build time with
/// `--dart-define=AZERPG_EXPLICIT_MODE=false` for a store build that cannot
/// allow explicit content (Google Play, #251). On by default.
///
/// The app's services are given it, so tests can set it. It is read directly
/// only where a store build must leave text out of its compiled code.
const explicitModeBuild = bool.fromEnvironment(
  'AZERPG_EXPLICIT_MODE',
  defaultValue: true,
);

/// How explicit a scene may be.
abstract final class Explicitness {
  /// Romantic or intimate moments cut away before anything explicit.
  static const fadeToBlack = 'fade_to_black';

  /// Romantic tension, affection and kissing, never explicit. A build
  /// without Explicit mode plays it as [fadeToBlack] (#251).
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
/// to avoid, so it never stays explicit silently. Such a build always fades
/// to black (#251): [Explicitness.suggestive] is played so, and a campaign
/// with no limits stored has the default ones.
ContentLimits? playableContentLimits(
  ContentLimits? limits, {
  required bool explicitModeAllowed,
}) {
  if (explicitModeAllowed) return limits;
  if (limits == null) return const ContentLimits();
  if (limits.explicitMode) {
    return ContentLimits(avoidedThemes: limits.avoidedThemes);
  }
  return limits.copyWith(explicitness: Explicitness.fadeToBlack);
}

/// The craft heat style's reminder that the narration never writes the
/// player character's inner life, as the narration contract says. A game
/// master story has no player character, so `gameMasterWording` drops it.
const heatPlayerCharacterRule =
    ' Do not narrate the player character\'s thoughts or feelings; show '
    'them through what they do and say.';

/// [instructions] followed by [adultsOnlyRule] (#1049), for the model
/// requests other than a turn or an outline that write character or story
/// text.
String withAdultsOnlyRule(String instructions) =>
    '$instructions\n\n$adultsOnlyRule';

/// [withAdultsOnlyRule] for the tools that fill in cards and campaigns. A
/// build without Explicit mode (#251) adds [nonSexualRule].
String withFillRules(
  String instructions, {
  bool explicitModeAllowed = explicitModeBuild,
}) => [
  withAdultsOnlyRule(instructions),
  if (!explicitModeAllowed) nonSexualRule,
].join('\n\n');

/// The protected safety-layer text for [limits]. [adultsOnlyRule] is always
/// part of it; with no limits stored ([limits] null) it is all there is.
/// With [ContentLimits.explicitMode] on it holds only the themes to avoid
/// and [adultsOnlyRule] (#676), and with [heatText] the writing instructions
/// it gives for the [ContentLimits.heat] (#698), used for story turns. The
/// text itself is kept out of the engine, in `lib/explicit/` (#251).
String contentLimitsText(
  ContentLimits? limits, {
  String Function(String heat)? heatText,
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
      if (heatText != null) '- ${heatText(set.heat)}',
      // Explicit mode never removes it.
      '- $adultsOnlyRule',
    ].join('\n');
  }
  return [
    'Content limits:',
    if (!set.romance)
      '- No romance: keep every relationship non-romantic and never write '
          'flirting, romantic or sexual content.'
    // Left out of a build without Explicit mode, text and all (#251).
    else if (explicitModeBuild && set.explicitness == Explicitness.suggestive)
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
