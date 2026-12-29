// The Dart engine's schemas match the retired backend's models field by
// field (#262). `fixtures/engine/schemas.json` was written from the
// backend's pydantic models before the backend was removed in #304, and is
// now frozen.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Backend models the engine does not use: imported cards and their repair,
/// which the client's card importer covers, and snapshots.
const _notPorted = {
  'CardDiagnostic',
  'RepairProposal',
  'CharacterCard',
  'Snapshot',
};

/// IDs of things the device stores. The backend requires a UUID; the engine
/// accepts the device's own IDs too (`RefType`).
const _deviceIds = {
  'Campaign.id',
  'Campaign.user_character_id',
  'Campaign.primary_npc_id',
  'Character.id',
  'Provenance.source_document_id',
  'Memory.source_turn_id',
  'Relationship.subject_id',
  'Relationship.object_id',
  'Relationship.source_turn_id',
  'WorldFact.source_turn_id',
  'NPCState.character_id',
  'Scene.location_id',
  'OutlineRequest.campaign_id',
  'OutlineDraft.campaign_id',
  'JournalEntry.campaign_id',
  'JournalEntry.turn_id',
  'SessionRecap.campaign_id',
  'SessionRecap.turn_ids',
  'Turn.id',
  'Turn.campaign_id',
};

/// Fields the device makes optional where the backend required them:
/// a simple-mode campaign may have no primary NPC (#432).
const _deviceOptional = {
  'Campaign.primary_npc_id',
  'Campaign.user_character_id',
};

/// Fields the device added after the backend was retired (ADR-009: new
/// engine features are built here). Each is optional, so a row stored
/// before it still reads: a dying character's death saves (#568).
/// Models with a check the device added, which the backend has no name for:
/// a game master story has no player character (#779).
const _deviceChecks = {'Campaign'};

const _deviceOnly = {
  // The way a relationship has to move for the beat (#1185).
  'Beat.relationship_direction',
  'Campaign.story_kind',
  'MechanicalState.death_save_successes',
  'MechanicalState.death_save_failures',
  'MechanicalState.resources_spent',
  'MechanicalState.hit_dice_spent',
  'MechanicalState.experience_points',
  'MechanicalState.current_activity',
  'MechanicalState.pursuit',
  'MechanicalState.held_bonuses',
  'MechanicalState.temporary_hit_points',
  'MechanicalState.gear_worn',
  'MechanicalState.attuned',
  'MechanicalState.charges_spent',
  'MechanicalState.condition_timers',
  'MechanicalState.concentration',
  'MechanicalState.long_rest_ended',
  'MechanicalState.died_at',
  'MechanicalState.dead_turns',
  'MechanicalState.revival_penalty',
  'NPCState.current_activity',
  'NPCState.pursuit',
  'NPCStateUpdates.current_activity',
  'NPCStateUpdates.pursuit',
};

class _MarkerEnv extends EngineEnv {
  @override
  String newId() => '<id>';

  @override
  String now() => '<now>';
}

void main() {
  final backend = jsonDecode(
    File('${fixtures.path}/schemas.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('every backend model is ported, or listed as left out', () {
    expect(engineSchemas.keys.toSet().intersection(_notPorted), isEmpty);
    expect({...engineSchemas.keys, ..._notPorted}, backend.keys.toSet());
  });

  final deviceIds = <String>{};
  final deviceOptional = <String>{};
  final deviceOnly = <String>{};
  for (final schema in engineSchemas.values) {
    test('${schema.name} matches the backend', () {
      final expected = backend[schema.name] as Map<String, dynamic>;
      final fields = [
        for (final field in schema.fields)
          if (_deviceOnly.contains('${schema.name}.${field.name}'))
            ...() {
              deviceOnly.add('${schema.name}.${field.name}');
              expect(field.isRequired, isFalse);
              return const <Map<String, Object?>>[];
            }()
          else
            () {
              final name = '${schema.name}.${field.name}';
              var type = field.type.describe();
              if (type.contains('ref')) {
                deviceIds.add(name);
                type = type.replaceAll('ref', 'uuid');
              }
              if (_deviceOptional.contains(name)) {
                // Optional here, required by the backend: it defaults to null
                // and is described as the backend required it.
                deviceOptional.add(name);
                expect(field.isRequired, isFalse, reason: name);
                expect(field.orElse!(_MarkerEnv()), isNull, reason: name);
                expect(type, endsWith('?'), reason: name);
                return {
                  'name': field.name,
                  'type': type.substring(0, type.length - 1),
                  'required': true,
                };
              }
              return {
                'name': field.name,
                'type': type,
                if (field.isRequired)
                  'required': true
                else
                  'default': field.orElse!(_MarkerEnv()),
              };
            }(),
      ];
      expect(fields, expected['fields']);
      expect(schema.retired.toList()..sort(), expected['retired']);
      expect(schema.checks.toList()..sort(), expected['checks']);
      expect(
        schema.before != null || schema.after != null,
        schema.checks.isNotEmpty || _deviceChecks.contains(schema.name),
        reason: 'a schema names the backend checks it ports',
      );
    });
  }

  test('only the IDs of things the device stores accept other IDs', () {
    expect(deviceIds, _deviceIds);
  });

  test('only the listed fields were added by the device', () {
    expect(deviceOnly, _deviceOnly);
  });

  test(
    'only the listed fields are optional where the backend required them',
    () {
      expect(deviceOptional, _deviceOptional);
    },
  );

  test('the NPC update fields are described as the turn prompt lists them', () {
    // `memory` is still read but not offered (#600): an NPC's memory is a
    // campaign fact. `current_activity` and `pursuit` are device only
    // (#836) and offered by `npcActivityContract`, so the backend's output
    // contract stays as it was.
    expect(NpcStateUpdates.fieldDescriptions.keys, [
      for (final field in NpcStateUpdates.schema.fields)
        if (!{'memory', 'current_activity', 'pursuit'}.contains(field.name))
          field.name,
    ]);
    final listed = [
      for (final entry in NpcStateUpdates.fieldDescriptions.entries)
        '- "${entry.key}": ${entry.value}',
    ].join('\n');
    expect(structuredOutputContract, contains(listed));
  });
}
