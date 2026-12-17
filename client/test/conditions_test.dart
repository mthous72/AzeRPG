// The SRD conditions table and the one condition parser (#876). The table is
// checked against the real bundled rules data, which the converter generates.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final data = jsonDecode(
    File('assets/srd/srd-5.2.1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final asset = (data['conditions'] as List).cast<Map<String, dynamic>>();

  group('the conditions table in the rules data', () {
    test('has the 15 SRD 5.2.1 conditions, in key order', () {
      expect(
        [for (final c in asset) c['key']],
        [
          'blinded',
          'charmed',
          'deafened',
          'exhaustion',
          'frightened',
          'grappled',
          'incapacitated',
          'invisible',
          'paralyzed',
          'petrified',
          'poisoned',
          'prone',
          'restrained',
          'stunned',
          'unconscious',
        ],
      );
    });

    test('holds a key, a name and flags only, no rules text', () {
      for (final c in asset) {
        expect(c.keys.toSet(), {
          'key',
          'name',
          'disadvantage_on_checks',
          'disadvantage_on_attacks_only',
          'auto_fail_saves',
          'speed_zero',
          'implies',
          'has_levels',
        }, reason: c['key'] as String);
        expect((c['name'] as String).length, lessThan(20));
      }
    });

    test('is the table the engine carries, so a turn needs no data', () {
      expect(srdConditions, hasLength(asset.length));
      for (var i = 0; i < asset.length; i++) {
        final json = asset[i];
        final rule = srdConditions[i];
        final reason = rule.key;
        expect(rule.key, json['key'], reason: reason);
        expect(rule.name, json['name'], reason: reason);
        expect(
          rule.disadvantageOnChecks,
          json['disadvantage_on_checks'],
          reason: reason,
        );
        expect(
          rule.disadvantageOnAttacksOnly,
          json['disadvantage_on_attacks_only'],
          reason: reason,
        );
        expect(rule.autoFailSaves, json['auto_fail_saves'], reason: reason);
        expect(rule.speedZero, json['speed_zero'], reason: reason);
        expect(rule.implies, json['implies'], reason: reason);
        expect(rule.hasLevels, json['has_levels'], reason: reason);
      }
    });

    test('only implies conditions in the table', () {
      final keys = {for (final c in asset) c['key']};
      for (final c in asset) {
        expect(keys, containsAll(c['implies'] as List));
      }
    });
  });

  group('parseCondition', () {
    test('finds every table entry by its name', () {
      for (final rule in srdConditions) {
        for (final text in [rule.name, rule.key, rule.name.toUpperCase()]) {
          final parsed = parseCondition(text);
          expect(parsed?.key, rule.key, reason: text);
          expect(parsed?.rule, same(rule), reason: text);
          expect(parsed?.note, isEmpty, reason: text);
        }
      }
    });

    test('is not case sensitive and ignores surrounding space', () {
      expect(parseCondition('  PoIsOnEd \n')?.key, 'poisoned');
    });

    test('returns the trailing note', () {
      final parsed = parseCondition('frightened of the dragon')!;
      expect(parsed.key, 'frightened');
      expect(parsed.note, 'of the dragon');
      expect(parseCondition('Prone (tripped)')?.note, '(tripped)');
      expect(parseCondition('poisoned - spider venom')?.note, '- spider venom');
    });

    test('reads the level of exhaustion, 1 when there is none', () {
      expect(parseCondition('exhaustion')?.level, 1);
      expect(parseCondition('Exhausted')?.level, 1);
      expect(parseCondition('exhaustion 2')?.level, 2);
      expect(parseCondition('Exhausted (level 3)')?.level, 3);
      expect(parseCondition('exhaustion 2')?.note, '2');
    });

    test('caps the level at 6', () {
      expect(parseCondition('exhaustion 6')?.level, 6);
      expect(parseCondition('exhaustion 9')?.level, 6);
      expect(parseCondition('exhaustion 12')?.level, 6);
      expect(parseCondition('exhaustion 99999999999999999999')?.level, 6);
    });

    test('gives no level to a condition without levels', () {
      expect(parseCondition('poisoned 3')?.level, isNull);
      expect(parseCondition('prone')?.level, isNull);
    });

    test('knows the flags of what it finds', () {
      expect(parseCondition('poisoned')!.rule.disadvantageOnChecks, isTrue);
      expect(parseCondition('prone')!.rule.disadvantageOnChecks, isFalse);
      expect(parseCondition('prone')!.rule.disadvantageOnAttacksOnly, isTrue);
      expect(parseCondition('stunned')!.rule.implies, ['incapacitated']);
      expect(parseCondition('paralyzed')!.rule.speedZero, isTrue);
    });

    test('returns null for a name that is not an SRD condition', () {
      for (final text in [
        '',
        '   ',
        'hasted',
        'on fire',
        'the poisoned one',
        'poisonedness',
        'poisoned2',
        'exhaustionx',
        'exhausting',
        'blindedly',
        '2 poisoned',
      ]) {
        expect(parseCondition(text), isNull, reason: '"$text"');
      }
    });

    test('conditionRule looks a key up', () {
      expect(conditionRule('prone')?.name, 'Prone');
      expect(conditionRule('exhausted'), isNull);
    });
  });
}
