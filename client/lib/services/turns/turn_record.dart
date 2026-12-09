/// One saved turn, as a turn provider loads it.
class TurnRecord {
  const TurnRecord({
    required this.id,
    this.playerInput = '',
    this.narration = '',
    this.sequence,
  });

  /// A turn read from its stored or served JSON. Throws a [FormatException]
  /// when it has no ID.
  factory TurnRecord.fromJson(Map<String, dynamic> json) {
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
    );
  }

  final String id;
  final String playerInput;
  final String narration;

  /// The turn's place in the campaign on this device. The backend orders
  /// turns itself and sends none.
  final int? sequence;

  Map<String, dynamic> toJson() => {
        'id': id,
        'player_input': playerInput,
        'narration': narration,
        if (sequence != null) 'sequence': sequence,
      };
}

/// [value] as stored, untrimmed, or ''.
String _string(Object? value) => value is String ? value : '';
