/// Advantage and disadvantage on a narrative check (#571): what gives a
/// check either, and how they combine.
///
/// The sources follow the SRD's rules, as far as a check (an ability check,
/// a skill check or a saving throw; the engine rolls no attacks) is
/// concerned:
///
/// - Poisoned: disadvantage on ability checks.
/// - Frightened: disadvantage on ability checks. The rules say "while the
///   source of fear is within line of sight", which the engine cannot know,
///   so it applies while the condition is recorded.
/// - Exhaustion: disadvantage on ability checks from level 1, and on saving
///   throws from level 3. The level is the first number in the condition
///   (`exhaustion 2`); with none it is 1. This is the SRD 5.1 rule; SRD
///   5.2.1 instead takes 2 per level from every d20 test, which would need
///   a modifier rather than disadvantage.
/// - Prone: disadvantage on the prone creature's attack rolls only, so no
///   check.
/// - Worn armor whose rules give stealth disadvantage (see
///   [stealthDisadvantageArmor]): disadvantage on Dexterity (Stealth)
///   checks.
/// - The model's own call, when it asks for advantage or disadvantage
///   because of the situation (see `CheckDecision.advantage`).
///
/// Conditions are matched by the words they start with, in any case, so
/// `Poisoned` and `frightened of the dragon` count. Any advantage and any
/// disadvantage cancel to a normal roll; several of one kind still give one.
///
/// The backend has no counterpart (ADR-009), so this has no parity
/// fixtures.
library;

import 'check_stats.dart';
import 'models.dart';
import 'py_text.dart';

/// The armor of the SRD 5.2.1 rules that gives disadvantage on Dexterity
/// (Stealth) checks, by item key: the bundled rules data's armor with
/// `stealth_disadvantage`. Kept here so a turn needs no rules data; a test
/// checks it against the data.
const stealthDisadvantageArmor = {
  'padded-armor',
  'scale-mail',
  'half-plate-armor',
  'ring-mail',
  'chain-mail',
  'splint-armor',
  'plate-armor',
};

/// The source the model's own call is shown as.
const situationAdvantageSource = 'the situation';

final _poisoned = RegExp(r'^poisoned\b');
final _frightened = RegExp(r'^frightened\b');
final _exhaustion = RegExp(r'^exhaust(?:ion|ed)\b');
final _number = RegExp(r'\d+');

/// One reason a check has advantage or disadvantage.
class AdvantageSource {
  const AdvantageSource(this.state, this.reason);

  /// [AdvantageState.advantage] or [AdvantageState.disadvantage].
  final String state;

  /// What gives it, as the player is shown it, such as `poisoned`.
  final String reason;
}

/// The advantage and disadvantage of one check, with their sources.
class CheckAdvantage {
  const CheckAdvantage([this.sources = const []]);

  /// Nothing gives the check advantage or disadvantage.
  static const none = CheckAdvantage();

  /// The sources as a rule check outcome stores them (see [json]). Any
  /// that cannot be read is left out, so a stored turn always reads.
  factory CheckAdvantage.fromJson(Object? payload) {
    if (payload is! Map) return none;
    final sources = payload['advantage_sources'];
    if (sources is! List) return none;
    return CheckAdvantage([
      for (final source in sources)
        if (source is Map &&
            (source['state'] == AdvantageState.advantage ||
                source['state'] == AdvantageState.disadvantage) &&
            source['reason'] is String &&
            pyStrip(source['reason'] as String).isNotEmpty)
          AdvantageSource(
              source['state'] as String, pyStrip(source['reason'] as String)),
    ]);
  }

  final List<AdvantageSource> sources;

  List<String> _reasons(String state) => [
        for (final source in sources)
          if (source.state == state) source.reason,
      ];

  /// What gives the check advantage.
  List<String> get advantages => _reasons(AdvantageState.advantage);

  /// What gives the check disadvantage.
  List<String> get disadvantages => _reasons(AdvantageState.disadvantage);

  /// How the check is rolled: one of [AdvantageState.values]. Advantage and
  /// disadvantage together cancel to [AdvantageState.normal].
  String get state =>
      switch ((advantages.isNotEmpty, disadvantages.isNotEmpty)) {
        (true, false) => AdvantageState.advantage,
        (false, true) => AdvantageState.disadvantage,
        _ => AdvantageState.normal,
      };

  /// The state and the sources, as a rule check outcome stores them.
  Map<String, dynamic> get json => {
        'advantage': state,
        'advantage_sources': [
          for (final source in sources)
            {'state': source.state, 'reason': source.reason},
        ],
      };

  /// How the check was rolled, for the player, such as `with disadvantage
  /// (poisoned)`; null when nothing gave advantage or disadvantage.
  String? get description {
    final up = advantages.join(', ');
    final down = disadvantages.join(', ');
    return switch (state) {
      AdvantageState.advantage => 'with advantage ($up)',
      AdvantageState.disadvantage => 'with disadvantage ($down)',
      _ when sources.isNotEmpty =>
        'with advantage ($up) and disadvantage ($down), which cancel',
      _ => null,
    };
  }
}

/// The advantage and disadvantage of a check of [kind] (one of
/// [CheckKind.values]), naming [skill] for a skill check, for a character
/// with [stats], when the model asked for [requested] (one of
/// [AdvantageState.values]). See the library comment for the rules.
CheckAdvantage checkAdvantage({
  required String kind,
  String? skill,
  String requested = AdvantageState.normal,
  CheckStats stats = CheckStats.none,
}) {
  final save = kind == CheckKind.savingThrow;
  final sources = <AdvantageSource>[];
  void disadvantage(String reason) {
    if (sources.any((source) => source.reason == reason)) return;
    sources.add(AdvantageSource(AdvantageState.disadvantage, reason));
  }

  for (final condition in stats.conditions) {
    final named = pyStrip(condition);
    final key = named.toLowerCase();
    if (_poisoned.hasMatch(key) || _frightened.hasMatch(key)) {
      if (!save) disadvantage(named);
    } else if (_exhaustion.hasMatch(key)) {
      final level = int.tryParse(_number.firstMatch(key)?.group(0) ?? '') ?? 1;
      if (level >= 3 || (level >= 1 && !save)) disadvantage(named);
    }
  }
  final armor = stats.stealthArmor;
  if (kind == CheckKind.skill &&
      skill != null &&
      skillKey(skill) == 'stealth' &&
      armor != null) {
    disadvantage(armor);
  }
  if (requested == AdvantageState.advantage ||
      requested == AdvantageState.disadvantage) {
    sources.add(AdvantageSource(requested, situationAdvantageSource));
  }
  return CheckAdvantage(List.unmodifiable(sources));
}
