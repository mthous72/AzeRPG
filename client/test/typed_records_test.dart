// Typed records and lenient JSON readers replace raw maps (#202).
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/json_coerce.dart';
import 'package:azerpg_client/services/turns/turn_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('json_coerce', () {
    test('jsonMap copies a map and ignores anything else', () {
      final source = {'a': 1};
      final copy = jsonMap(source);
      copy['b'] = 2;
      expect(source, {'a': 1});
      expect(jsonMap(null), isEmpty);
      expect(jsonMap('text'), isEmpty);
      expect(jsonMap([1]), isEmpty);
    });

    test('jsonText trims text and ignores anything else', () {
      expect(jsonText('  Mara '), 'Mara');
      expect(jsonText(null), '');
      expect(jsonText(42), '');
    });

    test('jsonStrings keeps non-empty strings', () {
      expect(jsonStrings([' brave ', '', 3, null, 'kind']), ['brave', 'kind']);
      expect(jsonStrings(' curious '), ['curious']);
      expect(jsonStrings('  '), isEmpty);
      expect(jsonStrings({'a': 'b'}), isEmpty);
      expect(jsonStrings(null), isEmpty);
    });
  });

  group('TurnRecord', () {
    test('reads a stored turn and writes it back', () {
      final json = {
        'id': 't1',
        'player_input': ' look ',
        'narration': 'Rain.',
        'sequence': 2,
      };
      final turn = TurnRecord.fromJson(json);
      expect(turn.id, 't1');
      expect(turn.playerInput, ' look ');
      expect(turn.narration, 'Rain.');
      expect(turn.sequence, 2);
      expect(turn.toJson(), json);
    });

    test('a served turn has no sequence and may lack text', () {
      final turn = TurnRecord.fromJson({'id': 't1', 'narration': 7});
      expect(turn.sequence, isNull);
      expect(turn.playerInput, '');
      expect(turn.narration, '');
      expect(turn.toJson().containsKey('sequence'), isFalse);
    });

    test('a turn without an ID is rejected', () {
      expect(
        () => TurnRecord.fromJson({'narration': 'x'}),
        throwsFormatException,
      );
      expect(() => TurnRecord.fromJson({'id': ''}), throwsFormatException);
    });
  });

  group('SavedCharacter', () {
    test('reads the saved character', () {
      final saved = SavedCharacter.fromJson({
        'id': 'c1',
        'name': 'Mara',
        'role': 'npc',
      });
      expect(saved.id, 'c1');
      expect(saved.name, 'Mara');
      expect(saved.role, 'npc');
    });

    test('a saved character without an ID is rejected', () {
      expect(
        () => SavedCharacter.fromJson({'name': 'Mara'}),
        throwsFormatException,
      );
      expect(() => SavedCharacter.fromJson({'id': 3}), throwsFormatException);
    });
  });

  group('DiagnosticCode', () {
    test('round-trips every wire value', () {
      for (final code in DiagnosticCode.values) {
        expect(DiagnosticCode.fromWire(code.wire), code);
      }
      expect(DiagnosticCode.fromWire('something_new'), isNull);
      expect(DiagnosticCode.fromWire(null), isNull);
    });

    test('a diagnostic reads its kind from the code', () {
      final diagnostic = CardDiagnostic.fromJson({
        'code': 'ambiguous_role',
        'severity': 'warning',
        'message': 'Role unclear',
      });
      expect(diagnostic.kind, DiagnosticCode.ambiguousRole);
      expect(diagnostic.isAmbiguousRole, isTrue);
      expect(CardDiagnostic.fromJson({'code': 'odd'}).kind, isNull);
    });
  });
}
