import '../../engine/engine.dart';

/// One saved turn, as a turn provider loads it.
class TurnRecord {
  const TurnRecord({
    required this.id,
    this.playerInput = '',
    this.narration = '',
    this.sequence,
    this.checks = const [],
    this.warnings = const [],
    this.deathSaveCharacters = const [],
    this.use,
  });

  /// What the player picked to use before the turn (#1317), or null.
  final ItemUse? use;

  /// A turn read from its stored or served JSON. Throws a [FormatException]
  /// when it has no ID. Without [checks], the turn's rolled checks are not
  /// read, as for a campaign played with no game mechanics.
  factory TurnRecord.fromJson(Map<String, dynamic> json, {bool checks = true}) {
    final id = json['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('A turn has no ID');
    }
    final sequence = json['sequence'];
    return TurnRecord(
      id: id,
      playerInput: _string(json['player_input']),
      narration: _string(json['narration']),
      sequence: sequence is num ? sequence.toInt() : null,
      // A death save (#568) is shown before the turn's check, as in play.
      checks: checks
          ? [
              ...savedDeathSaves(json['outcomes']),
              ...savedItemUseLines(json['outcomes']),
              ..._checks(json['rules_results'], json['outcomes']),
              ...savedHazardRolls(json['outcomes']),
              ...savedAttackRolls(json['outcomes']),
            ]
          : const [],
      warnings: savedWarnings(json['outcomes']),
      use: savedItemUse(json['outcomes']),
      deathSaveCharacters: checks
          ? savedDeathSaveCharacters(json['outcomes'])
          : const [],
    );
  }

  /// Each stored rules result that can be read, as the player is shown it,
  /// with what gave it advantage or disadvantage (#571), which the turn's
  /// rule check outcomes keep in the same order.
  static List<String> _checks(Object? results, Object? outcomes) {
    final shown = <String>[];
    if (results is! List) return shown;
    final payloads = [
      if (outcomes is List)
        for (final outcome in outcomes)
          if (outcome is Map && outcome['kind'] == ruleCheckOutcomeKind)
            outcome['payload'],
    ];
    for (final (index, result) in results.indexed) {
      final payload = index < payloads.length ? payloads[index] : null;
      // A group check (#1127) keeps the lines it was shown as.
      if (payload is Map && payload[groupKey] is List) {
        shown.add((payload[groupKey] as List).whereType<String>().join('\n'));
        continue;
      }
      try {
        shown.add(
          describeCheck(
            RuleCheckResult.validate(result),
            advantage: CheckAdvantage.fromJson(
              index < payloads.length ? payloads[index] : null,
            ),
            actor: checkActorOf(
              index < payloads.length ? payloads[index] : null,
            ),
          ),
        );
      } on EngineValueError {
        // A result that cannot be read is not shown.
      } on TypeError {
        // As above.
      }
    }
    return shown;
  }

  final String id;
  final String playerInput;
  final String narration;

  /// The turn's place in the campaign on this device. The backend orders
  /// turns itself and sends none.
  final int? sequence;

  /// The narrative checks rolled for the turn, each as the player is shown
  /// it. Not part of [toJson]: they are read from the turn's stored rules
  /// results.
  final List<String> checks;

  /// The continuity warnings the turn was saved with (see
  /// `continuityWarnings`). Not part of [toJson], like [checks].
  final List<String> warnings;

  /// The NPC ID each death save in [checks] was rolled for, in order (#847):
  /// null for the player character's. Not part of [toJson], like [checks].
  final List<String?> deathSaveCharacters;

  Map<String, dynamic> toJson() => {
    'id': id,
    'player_input': playerInput,
    'narration': narration,
    if (sequence != null) 'sequence': sequence,
  };
}

/// [value] as stored, untrimmed, or ''.
String _string(Object? value) => value is String ? value : '';
