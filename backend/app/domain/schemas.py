from datetime import datetime
from enum import StrEnum
from typing import Any
from uuid import UUID, uuid4

from pydantic import BaseModel, ConfigDict, Field, model_validator

SCHEMA_VERSION = 1


class DomainModel(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class CharacterRole(StrEnum):
    USER = "user"
    NPC = "npc"


class BeatStatus(StrEnum):
    PLANNED = "planned"
    ACTIVE = "active"
    COMPLETED = "completed"
    SKIPPED = "skipped"
    INVALIDATED = "invalidated"
    REPLACED = "replaced"


class Visibility(StrEnum):
    PLAYER = "player"
    DIRECTOR = "director"


class FactStatus(StrEnum):
    KNOWN = "known"
    UNKNOWN = "unknown"
    PRIVATE = "private"


class PromptLayerName(StrEnum):
    ENGINE = "engine"
    SX5 = "sx5"
    CAMPAIGN = "campaign"
    CHARACTER = "character"
    SCENE = "scene"
    RULES = "rules"
    SAFETY = "safety"


class PromptLayer(DomainModel):
    name: PromptLayerName
    content: str = ""
    visible_to_player: bool = False
    protected: bool = False
    version: int = Field(default=1, ge=1)


class ModelSettings(DomainModel):
    model: str = Field(default="openai/gpt-4o-mini", min_length=1, max_length=200)
    temperature: float = Field(default=0.7, ge=0, le=2)
    max_output_tokens: int = Field(default=2048, ge=128, le=32768)


class CampaignPromptSettings(DomainModel):
    story_tone: str = ""
    world_rules: str = ""
    custom_instructions: str = ""
    content_boundaries: str = ""
    model_settings: ModelSettings = Field(default_factory=ModelSettings)
    prompt_version: int = Field(default=1, ge=1)


class AbilityScores(DomainModel):
    strength: int = Field(ge=1, le=30)
    dexterity: int = Field(ge=1, le=30)
    constitution: int = Field(ge=1, le=30)
    intelligence: int = Field(ge=1, le=30)
    wisdom: int = Field(ge=1, le=30)
    charisma: int = Field(ge=1, le=30)


class SourceFormat(StrEnum):
    MARKDOWN = "markdown"
    JSON = "json"
    PNG = "png"
    GENERATED = "generated"


class RepairStatus(StrEnum):
    ORIGINAL = "original"
    INFERRED = "inferred"
    REPAIRED = "repaired"
    NEEDS_REVIEW = "needs_review"


class Provenance(DomainModel):
    source_format: SourceFormat = SourceFormat.GENERATED
    source_document_id: UUID | None = None
    source_name: str | None = Field(default=None, max_length=300)
    imported_at: datetime | None = None
    repair_status: RepairStatus = RepairStatus.ORIGINAL
    confidence: float | None = Field(default=None, ge=0, le=1)


class CharacterSourceDocument(DomainModel):
    """The immutable input from which a normalized character was created."""

    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    format: SourceFormat
    name: str | None = Field(default=None, max_length=300)
    content: str = ""
    content_sha256: str = Field(min_length=64, max_length=64)
    imported_at: datetime = Field(default_factory=datetime.utcnow)


class CampaignBoundaryProfile(DomainModel):
    """Campaign-level safety and content boundaries kept separate from story text."""

    schema_version: int = SCHEMA_VERSION
    allowed_topics: list[str] = Field(default_factory=list)
    excluded_topics: list[str] = Field(default_factory=list)
    rating: str = Field(default="teen", min_length=1, max_length=50)
    custom_instructions: str = Field(default="", max_length=10000)


class MechanicalChangeType(StrEnum):
    DAMAGE = "damage"
    HEALING = "healing"
    CONDITION_ADDED = "condition_added"
    CONDITION_REMOVED = "condition_removed"


class MechanicalChangeRecord(DomainModel):
    change_type: MechanicalChangeType
    amount: int = Field(default=0, ge=0)
    condition: str | None = None
    previous_value: int | None = None
    resulting_value: int | None = None
    source: str = Field(min_length=1, max_length=100)
    reason: str = Field(min_length=1, max_length=2000)
    created_at: datetime = Field(default_factory=datetime.utcnow)


class MechanicalState(DomainModel):
    ability_scores: AbilityScores | None = None
    armor_class: int | None = Field(default=None, ge=0)
    hit_points_current: int | None = Field(default=None, ge=0)
    hit_points_maximum: int | None = Field(default=None, ge=0)
    level: int | None = Field(default=None, ge=1, le=20)
    proficiency_bonus: int | None = Field(default=None, ge=2, le=6)
    hit_dice: str | None = Field(default=None, max_length=50)
    speed: int | None = Field(default=None, ge=0)
    saving_throws: dict[str, int] = Field(default_factory=dict)
    skills: dict[str, int] = Field(default_factory=dict)
    languages: list[str] = Field(default_factory=list)
    proficiencies: list[str] = Field(default_factory=list)
    inventory: list[str] = Field(default_factory=list)
    resources: dict[str, int] = Field(default_factory=dict)
    conditions: list[str] = Field(default_factory=list)
    audit_history: list[MechanicalChangeRecord] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_hit_points(self) -> "MechanicalState":
        if (
            self.hit_points_current is not None
            and self.hit_points_maximum is not None
            and self.hit_points_current > self.hit_points_maximum
        ):
            raise ValueError("current hit points cannot exceed maximum hit points")
        return self


class Character(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    name: str = Field(min_length=1, max_length=200)
    role: CharacterRole
    description: str = ""
    aliases: list[str] = Field(default_factory=list)
    goals: list[str] = Field(default_factory=list)
    personality: list[str] = Field(default_factory=list)
    mechanical: MechanicalState | None = None
    provenance: Provenance = Field(default_factory=Provenance)
    source_document_id: UUID | None = None
    extensions: dict[str, Any] = Field(default_factory=dict)


class Location(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    name: str = Field(min_length=1, max_length=200)
    description: str = ""
    parent_location_id: UUID | None = None
    director_notes: str = ""


class DiagnosticSeverity(StrEnum):
    INFO = "info"
    WARNING = "warning"
    ERROR = "error"


class DiagnosticCode(StrEnum):
    INVALID_JSON = "invalid_json"
    MISSING_REQUIRED_FIELD = "missing_required_field"
    AMBIGUOUS_ROLE = "ambiguous_role"
    INVALID_NUMERIC_VALUE = "invalid_numeric_value"
    INCOMPLETE_ABILITY_SCORES = "incomplete_ability_scores"
    OUT_OF_RANGE_ABILITY_SCORE = "out_of_range_ability_score"
    CONFLICTING_FIELD = "conflicting_field"
    UNSUPPORTED_FIELD = "unsupported_field"
    INFERRED_VALUE = "inferred_value"


class CardDiagnostic(DomainModel):
    code: DiagnosticCode
    severity: DiagnosticSeverity
    message: str
    field_path: str | None = None
    source_section: str | None = None
    source_line: int | None = Field(default=None, ge=1)
    requires_review: bool = False


class RepairProposalStatus(StrEnum):
    PENDING = "pending"
    APPROVED = "approved"
    REJECTED = "rejected"
    EDITED = "edited"


class RepairProposal(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    field_path: str = Field(min_length=1)
    original_value: Any = None
    proposed_value: Any = None
    reason: str = Field(min_length=1)
    confidence: float = Field(ge=0, le=1)
    diagnostic_code: DiagnosticCode | None = None
    status: RepairProposalStatus = RepairProposalStatus.PENDING


class CharacterCard(DomainModel):
    character: Character
    raw_content: str = ""
    diagnostics: list[CardDiagnostic] = Field(default_factory=list)
    repair_proposals: list[RepairProposal] = Field(default_factory=list)
    source_format: SourceFormat = SourceFormat.GENERATED

    @property
    def diagnostic_messages(self) -> list[str]:
        return [diagnostic.message for diagnostic in self.diagnostics]


class NPCProposalStatus(StrEnum):
    PENDING = "pending"
    APPROVED = "approved"
    REJECTED = "rejected"


class Memory(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    content: str = Field(min_length=1, max_length=2000)
    visibility: Visibility = Visibility.DIRECTOR
    importance: float = Field(default=0.5, ge=0, le=1)
    confidence: float = Field(default=1.0, ge=0, le=1)
    source_turn_id: UUID | None = None
    created_at: datetime = Field(default_factory=datetime.utcnow)


class NPCMemory(Memory):
    """Compatibility name for memories owned by an NPC."""


class Relationship(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    subject_id: UUID
    object_id: UUID
    value: float = Field(default=0, ge=-1, le=1)
    label: str = Field(default="", max_length=100)
    visibility: Visibility = Visibility.DIRECTOR
    source_turn_id: UUID | None = None
    updated_at: datetime = Field(default_factory=datetime.utcnow)


class WorldFact(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    statement: str = Field(min_length=1, max_length=2000)
    status: FactStatus = FactStatus.KNOWN
    visibility: Visibility = Visibility.DIRECTOR
    confidence: float = Field(default=1.0, ge=0, le=1)
    source_turn_id: UUID | None = None
    created_at: datetime = Field(default_factory=datetime.utcnow)


class NPCStateUpdateProposal(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    updates: dict[str, Any] = Field(default_factory=dict)
    source: str = Field(min_length=1, max_length=100)
    reason: str = Field(min_length=1, max_length=2000)
    status: NPCProposalStatus = NPCProposalStatus.PENDING
    created_at: datetime = Field(default_factory=datetime.utcnow)


class NPCState(DomainModel):
    character_id: UUID
    emotions: dict[str, float] = Field(default_factory=dict)
    goals: list[str] = Field(default_factory=list)
    knowledge: list[str] = Field(default_factory=list)
    relationships: dict[str, float] = Field(default_factory=dict)
    relationship_records: list[Relationship] = Field(default_factory=list)
    world_facts: list[WorldFact] = Field(default_factory=list)
    private_notes: list[str] = Field(default_factory=list)
    memories: list[NPCMemory] = Field(default_factory=list)
    update_history: list[NPCStateUpdateProposal] = Field(default_factory=list)


class BeatTransition(DomainModel):
    from_status: BeatStatus
    to_status: BeatStatus
    source: str = Field(min_length=1, max_length=100)
    reason: str = Field(min_length=1, max_length=2000)
    outline_version: int = Field(default=1, ge=1)
    created_at: datetime = Field(default_factory=datetime.utcnow)
    related_beat_id: UUID | None = None


class Beat(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    title: str = Field(min_length=1, max_length=200)
    objective: str = Field(min_length=1)
    status: BeatStatus = BeatStatus.PLANNED
    player_summary: str = ""
    director_notes: str = ""
    possible_outcomes: list["PossibleOutcome"] = Field(default_factory=list)
    parent_beat_id: UUID | None = None
    transition_history: list[BeatTransition] = Field(default_factory=list)
    revision_reason: str | None = None


class Scene(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    title: str = Field(min_length=1, max_length=200)
    location_id: UUID | None = None
    objective: str = ""
    beat_ids: list[UUID] = Field(default_factory=list)
    active_beat_id: UUID | None = None
    director_notes: str = ""
    possible_outcomes: list["PossibleOutcome"] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_scene_references(self) -> "Scene":
        if len(self.beat_ids) != len(set(self.beat_ids)):
            raise ValueError("scene beat_ids must be unique")
        if self.active_beat_id is not None and self.active_beat_id not in self.beat_ids:
            raise ValueError("active_beat_id must reference a scene beat")
        return self


class Act(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    title: str = Field(min_length=1, max_length=200)
    purpose: str = ""
    scene_ids: list[UUID] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_act_references(self) -> "Act":
        if len(self.scene_ids) != len(set(self.scene_ids)):
            raise ValueError("act scene_ids must be unique")
        return self


class OutlineMode(StrEnum):
    GUIDED = "guided"
    FREEFORM = "freeform"
    SURPRISE_ME = "surprise_me"


class OutlineReviewStatus(StrEnum):
    DRAFT = "draft"
    ACCEPTED = "accepted"
    REJECTED = "rejected"


class OutlineChange(DomainModel):
    source: str = Field(min_length=1, max_length=100)
    reason: str = Field(min_length=1, max_length=2000)
    version: int = Field(ge=1)
    created_at: datetime = Field(default_factory=datetime.utcnow)


class PossibleOutcome(DomainModel):
    label: str = Field(min_length=1, max_length=200)
    player_summary: str = ""
    director_notes: str = ""


class PacingSuggestion(DomainModel):
    message: str = Field(min_length=1, max_length=1000)
    scene_id: UUID | None = None
    beat_id: UUID | None = None
    dismissible: bool = True
    generated: bool = True


class OutlineRequest(DomainModel):
    campaign_id: UUID | None = None
    mode: OutlineMode
    brief: str = Field(min_length=1, max_length=10000)
    act_count: int = Field(default=1, ge=1, le=6)
    scenes_per_act: int = Field(default=2, ge=1, le=8)
    beats_per_scene: int = Field(default=3, ge=1, le=12)
    constraints: list[str] = Field(default_factory=list)


class OutlineDraft(DomainModel):
    schema_version: int = SCHEMA_VERSION
    campaign_id: UUID
    version: int = Field(default=1, ge=1)
    previous_version: int | None = Field(default=None, ge=1)
    mode: OutlineMode
    brief: str
    acts: list[Act] = Field(min_length=1)
    scenes: list[Scene] = Field(min_length=1)
    beats: list[Beat] = Field(min_length=1)
    generation_notes: list[str] = Field(default_factory=list)
    review_status: OutlineReviewStatus = OutlineReviewStatus.DRAFT
    change_history: list[OutlineChange] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_hierarchy_and_version(self) -> "OutlineDraft":
        if self.version == 1 and self.previous_version is not None:
            raise ValueError("version 1 cannot have a previous_version")
        if self.version > 1 and self.previous_version != self.version - 1:
            raise ValueError("outline versions must link to the immediately previous version")

        acts = {act.id: act for act in self.acts}
        scenes = {scene.id: scene for scene in self.scenes}
        beats = {beat.id: beat for beat in self.beats}
        if len(acts) != len(self.acts) or len(scenes) != len(self.scenes) or len(beats) != len(self.beats):
            raise ValueError("outline IDs must be unique")
        for act in self.acts:
            if any(scene_id not in scenes for scene_id in act.scene_ids):
                raise ValueError("act references a missing scene")
        for scene in self.scenes:
            if any(beat_id not in beats for beat_id in scene.beat_ids):
                raise ValueError("scene references a missing beat")
        for beat in self.beats:
            if beat.parent_beat_id is not None and beat.parent_beat_id not in beats:
                raise ValueError("beat parent_beat_id must reference a beat in the outline")
            if beat.parent_beat_id == beat.id:
                raise ValueError("beat cannot be its own parent")
        return self


class Campaign(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    title: str = Field(min_length=1, max_length=200)
    premise: str = ""
    user_character_id: UUID
    primary_npc_id: UUID
    primary_npc_state: NPCState | None = None
    prompt_settings: CampaignPromptSettings = Field(default_factory=CampaignPromptSettings)
    boundaries: CampaignBoundaryProfile = Field(default_factory=CampaignBoundaryProfile)
    act_ids: list[UUID] = Field(default_factory=list)
    location_ids: list[UUID] = Field(default_factory=list)
    active_act_id: UUID | None = None
    active_scene_id: UUID | None = None

    @model_validator(mode="after")
    def validate_campaign_references(self) -> "Campaign":
        if len(self.act_ids) != len(set(self.act_ids)):
            raise ValueError("campaign act_ids must be unique")
        if self.active_act_id is not None and self.active_act_id not in self.act_ids:
            raise ValueError("active_act_id must reference a campaign act")
        if len(self.location_ids) != len(set(self.location_ids)):
            raise ValueError("campaign location_ids must be unique")
        return self


class GenerationRequest(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    campaign_id: UUID
    provider: str = Field(min_length=1, max_length=100)
    model: str = Field(min_length=1, max_length=200)
    prompt_version: int = Field(default=1, ge=1)
    created_at: datetime = Field(default_factory=datetime.utcnow)


class GenerationResult(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    request_id: UUID
    output: str = ""
    structured_payload: dict[str, Any] = Field(default_factory=dict)
    created_at: datetime = Field(default_factory=datetime.utcnow)


class CheckKind(StrEnum):
    ABILITY = "ability"
    SKILL = "skill"
    SAVING_THROW = "saving_throw"


class AdvantageState(StrEnum):
    NORMAL = "normal"
    ADVANTAGE = "advantage"
    DISADVANTAGE = "disadvantage"


class RollBreakdown(DomainModel):
    rolls: list[int] = Field(min_length=1)
    selected_roll: int = Field(ge=1, le=20)
    ability_modifier: int
    proficiency_bonus: int = 0
    other_modifier: int = 0
    total: int
    dc: int = Field(ge=0, le=100)
    success: bool
    natural_one: bool = False
    natural_twenty: bool = False


class NarrativeCheckRequest(DomainModel):
    check_kind: CheckKind
    ability: str = Field(min_length=1, max_length=50)
    skill_or_save: str | None = Field(default=None, max_length=100)
    ability_score: int = Field(ge=1, le=30)
    dc: int = Field(ge=0, le=100)
    proficiency_bonus: int = Field(default=0, ge=0, le=20)
    proficient: bool = False
    other_modifier: int = Field(default=0, ge=-100, le=100)
    advantage: AdvantageState = AdvantageState.NORMAL
    seed: int | None = None


class RuleCheckResult(DomainModel):
    check_kind: CheckKind
    ability: str
    skill_or_save: str | None = None
    breakdown: RollBreakdown
    explanation: str


class TurnProposal(DomainModel):
    """An LLM suggestion. It becomes authoritative state only after backend validation (ADR-003)."""

    id: UUID = Field(default_factory=uuid4)
    type: str = Field(min_length=1, max_length=100)
    payload: dict[str, Any] = Field(default_factory=dict)
    source: str = Field(default="llm", min_length=1, max_length=100)
    reason: str = Field(default="", max_length=1000)

    def __getitem__(self, key: str) -> Any:
        """Keep legacy read access working while exposing a typed proposal."""
        if key == "updates":
            return self.payload
        return getattr(self, key)

    @model_validator(mode="before")
    @classmethod
    def normalize_legacy_proposal(cls, value: Any) -> Any:
        if isinstance(value, dict) and "payload" not in value:
            result = dict(value)
            proposal_type = result.pop("type", "unknown")
            payload = result.pop("updates", result.pop("data", {}))
            if not isinstance(payload, dict):
                payload = {"value": payload}
            result.update({"type": proposal_type, "payload": payload})
            return result
        return value


class TurnOutcome(DomainModel):
    """A deterministic result produced while resolving a turn."""

    id: UUID = Field(default_factory=uuid4)
    kind: str = Field(min_length=1, max_length=100)
    payload: dict[str, Any] = Field(default_factory=dict)
    authoritative: bool = True


class JournalEntry(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    campaign_id: UUID
    turn_id: UUID
    title: str = Field(min_length=1, max_length=200)
    summary: str = Field(min_length=1, max_length=2000)
    event_type: str = Field(min_length=1, max_length=100)
    act_id: UUID | None = None
    scene_id: UUID | None = None
    beat_id: UUID | None = None
    created_at: datetime = Field(default_factory=datetime.utcnow)


class SessionRecap(DomainModel):
    campaign_id: UUID
    turn_ids: list[UUID] = Field(default_factory=list)
    summary: str = ""
    current_objective: str = ""
    unresolved_tensions: list[str] = Field(default_factory=list)
    journal_entries: list[JournalEntry] = Field(default_factory=list)


class Turn(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    campaign_id: UUID
    player_input: str = Field(min_length=1)
    request_fingerprint: str | None = None
    narration: str = ""
    rules_results: list[RuleCheckResult] = Field(default_factory=list)
    proposed_updates: list[TurnProposal] = Field(default_factory=list)
    outcomes: list[TurnOutcome] = Field(default_factory=list)
    applied_update_ids: list[UUID] = Field(default_factory=list)
    created_at: datetime = Field(default_factory=datetime.utcnow)


class Snapshot(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION
    campaign_id: UUID
    sequence: int = Field(ge=0)
    state: dict[str, Any]
    integrity_sha256: str = Field(min_length=64, max_length=64)
    created_at: datetime = Field(default_factory=datetime.utcnow)
