/// The campaign engine, on the device (ADR-009).
///
/// A port of the Python backend's engine (`backend/app/engine` and the
/// models of `backend/app/domain/schemas.py`). It is pure Dart: no Flutter,
/// no storage and no network, so it runs the same on every platform.
///
/// The backend was retired in #304 (ADR-010). Where these files say "the
/// backend" or name a `backend/` file, they mean that Python code, which
/// is in the git history before #304. Its results are frozen in
/// `fixtures/engine`, which `client/test/engine/parity_test.dart` runs.
library;

export 'src/ability_generation.dart';
export 'src/beat_transitions.dart';
export 'src/campaign_cast.dart';
export 'src/campaign_facts.dart';
export 'src/campaign_type.dart';
export 'src/character_sheet.dart';
export 'src/content_limits.dart';
export 'src/age_gate.dart';
export 'src/age_screen.dart';
export 'src/sexual_content.dart';
export 'src/character_age.dart';
export 'src/refusal_check.dart';
export 'src/check_advantage.dart';
export 'src/check_decision.dart';
export 'src/check_stats.dart';
export 'src/concentration.dart';
export 'src/condition_timers.dart';
export 'src/death_aid.dart';
export 'src/conditions.dart';
export 'src/context.dart';
export 'src/continuity.dart';
export 'src/death_saves.dart';
export 'src/inventory.dart';
export 'src/standing.dart';
export 'src/kept_difficulty.dart';
export 'src/moved_locks.dart';
export 'src/worn_gear.dart';
export 'src/attitude.dart';
export 'src/class_powers.dart';
export 'src/class_resources.dart';
export 'src/rests.dart';
export 'src/continuity_warnings.dart';
export 'src/award_limits.dart';
export 'src/engine_rules.dart';
export 'src/experience.dart';
export 'src/errors.dart';
export 'src/example_dialogue.dart';
export 'src/house_rules.dart';
export 'src/journal.dart';
export 'src/level_up.dart';
export 'src/held_bonuses.dart';
export 'src/history_cap.dart';
export 'src/memory_search.dart';
export 'src/legacy_npc_memories.dart';
export 'src/location_edits.dart';
export 'src/location_proposals.dart';
export 'src/location_suggestions.dart';
export 'src/locations.dart';
export 'src/map_layout.dart';
export 'src/mechanics.dart';
export 'src/money_text.dart';
export 'src/narration_judge.dart';
export 'src/models.dart';
export 'src/move_proposals.dart';
export 'src/names_in_play.dart';
export 'src/narration_style.dart';
export 'src/cast_activity.dart';
export 'src/npc_activity.dart';
export 'src/narration_variety.dart';
export 'src/npc_intent.dart';
export 'src/npc_state.dart';
export 'src/outline.dart';
export 'src/outline_cast.dart';
export 'src/outline_edits.dart';
export 'src/outline_position.dart';
export 'src/outline_judge.dart';
export 'src/outline_progress.dart';
export 'src/outline_reply.dart';
export 'src/outline_story.dart';
export 'src/pacing.dart';
export 'src/play_style.dart';
export 'src/py_json.dart' show pyJsonDecode;
export 'src/py_random.dart';
export 'src/py_text.dart' show cutText, cutTextStart, pyPromptLine;
export 'src/relationship_pace.dart';
export 'src/relationship_status.dart';
export 'src/reply_json.dart';
export 'src/rules.dart';
export 'src/scene_presence.dart';
export 'src/fight.dart';
export 'src/fight_round.dart';
export 'src/fight_spoils.dart';
export 'src/drawn_hazards.dart';
export 'src/feature_play.dart';
export 'src/hazard_play.dart';
export 'src/hazards.dart';
export 'src/tool_checks.dart';
export 'src/passive_perception.dart';
export 'src/place_features.dart';
export 'src/scene_danger.dart';
export 'src/world_clock.dart';
export 'src/schema.dart';
export 'src/sheet_derivation.dart';
export 'src/sheet_summary.dart';
export 'src/srd_rules.dart';
export 'src/stall.dart';
export 'src/starting_prompts.dart';
export 'src/story_details.dart';
export 'src/story_map.dart';
export 'src/speaker_tags.dart';
export 'src/story_summary.dart';
export 'src/timestamp.dart';
export 'src/turn_history.dart';
export 'src/turn_mechanics.dart';
export 'src/turn_output.dart';
export 'src/turn_reply.dart';
export 'src/turn_resolution.dart';
