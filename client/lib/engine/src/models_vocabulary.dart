// The words the backend's enums hold.
// Part of models.dart.

part of 'models.dart';

// --- Enumerations: the words the backend's enums hold ----------------------

abstract final class CharacterRole {
  static const user = 'user';
  static const npc = 'npc';
  static const values = [user, npc];
}

abstract final class BeatStatus {
  static const planned = 'planned';
  static const active = 'active';
  static const completed = 'completed';
  static const skipped = 'skipped';
  static const invalidated = 'invalidated';
  static const replaced = 'replaced';
  static const values = [
    planned,
    active,
    completed,
    skipped,
    invalidated,
    replaced,
  ];
}

abstract final class Visibility {
  static const player = 'player';
  static const director = 'director';
  static const values = [player, director];
}

abstract final class FactStatus {
  static const known = 'known';
  static const unknown = 'unknown';
  static const private = 'private';
  static const values = [known, unknown, private];
}

abstract final class PromptLayerName {
  static const engine = 'engine';
  static const sx5 = 'sx5';
  static const campaign = 'campaign';
  static const character = 'character';
  static const scene = 'scene';
  static const rules = 'rules';
  static const safety = 'safety';
  static const values = [
    engine,
    sx5,
    campaign,
    character,
    scene,
    rules,
    safety,
  ];
}

abstract final class SourceFormat {
  static const markdown = 'markdown';
  static const json = 'json';
  static const png = 'png';
  static const generated = 'generated';
  static const values = [markdown, json, png, generated];
}

abstract final class RepairStatus {
  static const original = 'original';
  static const inferred = 'inferred';
  static const repaired = 'repaired';
  static const needsReview = 'needs_review';
  static const values = [original, inferred, repaired, needsReview];
}

abstract final class MechanicalChangeType {
  static const damage = 'damage';
  static const healing = 'healing';
  static const conditionAdded = 'condition_added';
  static const conditionRemoved = 'condition_removed';
  static const values = [damage, healing, conditionAdded, conditionRemoved];
}

abstract final class NpcProposalStatus {
  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';
  static const values = [pending, approved, rejected];
}

abstract final class OutlineMode {
  static const guided = 'guided';
  static const freeform = 'freeform';
  static const surpriseMe = 'surprise_me';
  static const values = [guided, freeform, surpriseMe];
}

abstract final class OutlineReviewStatus {
  static const draft = 'draft';
  static const accepted = 'accepted';
  static const rejected = 'rejected';
  static const values = [draft, accepted, rejected];
}

abstract final class CheckKind {
  static const ability = 'ability';
  static const skill = 'skill';
  static const savingThrow = 'saving_throw';
  static const values = [ability, skill, savingThrow];
}

abstract final class AdvantageState {
  static const normal = 'normal';
  static const advantage = 'advantage';
  static const disadvantage = 'disadvantage';
  static const values = [normal, advantage, disadvantage];
}
