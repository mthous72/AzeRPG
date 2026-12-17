import 'package:azerpg_client/services/npc_state/npc_state_service.dart';

/// The texts of an [NpcStateView]'s entries, without their pins (#487).
List<String> texts(List<NpcEntry> entries) => [
  for (final entry in entries) entry.text,
];

/// The scores of an [NpcStateView]'s relationship entries, without their
/// pins (#487).
List<NpcScore> scores(List<NpcScoreEntry> entries) => [
  for (final entry in entries) (name: entry.name, value: entry.value),
];
