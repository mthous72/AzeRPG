// The Dart engine's schemas match the backend's models field by field
// (#262). `fixtures/engine/schemas.json` is written from the backend's
// pydantic models by `backend/tools/engine_fixtures.py`; a backend test
// keeps it current. A new field, limit, default or model check on the
// backend fails here until the port has it too.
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

class _MarkerEnv extends EngineEnv {
  @override
  String newId() => '<id>';

  @override
  String now() => '<now>';
}

void main() {
  final backend =
      jsonDecode(File('${fixtures.path}/schemas.json').readAsStringSync())
          as Map<String, dynamic>;

  test('every backend model is ported, or listed as left out', () {
    expect(engineSchemas.keys.toSet().intersection(_notPorted), isEmpty);
    expect({...engineSchemas.keys, ..._notPorted}, backend.keys.toSet());
  });

  final deviceIds = <String>{};
  for (final schema in engineSchemas.values) {
    test('${schema.name} matches the backend', () {
      final expected = backend[schema.name] as Map<String, dynamic>;
      final fields = [
        for (final field in schema.fields)
          () {
            var type = field.type.describe();
            if (type.contains('ref')) {
              deviceIds.add('${schema.name}.${field.name}');
              type = type.replaceAll('ref', 'uuid');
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
      expect(schema.before != null || schema.after != null,
          schema.checks.isNotEmpty,
          reason: 'a schema names the backend checks it ports');
    });
  }

  test('only the IDs of things the device stores accept other IDs', () {
    expect(deviceIds, _deviceIds);
  });

  test('the NPC update fields are described as the turn prompt lists them', () {
    expect(NpcStateUpdates.fieldDescriptions.keys,
        [for (final field in NpcStateUpdates.schema.fields) field.name]);
    final listed = [
      for (final entry in NpcStateUpdates.fieldDescriptions.entries)
        '- "${entry.key}": ${entry.value}',
    ].join('\n');
    expect(structuredOutputContract, contains(listed));
  });
}
