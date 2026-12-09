from datetime import UTC, datetime
from enum import StrEnum
from typing import Annotated, Any, ClassVar
from uuid import UUID, uuid4

from pydantic import AfterValidator, BaseModel, ConfigDict, Field, model_validator

SCHEMA_VERSION = 1


def utc_now() -> datetime:
    """The current time, timezone-aware in UTC. The default for every timestamp."""
    return datetime.now(UTC)


def _as_utc(value: datetime) -> datetime:
    # Payloads saved before timestamps were timezone-aware hold naive UTC times.
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)


# A timestamp, always timezone-aware in UTC; naive input is read as UTC.
UtcDateTime = Annotated[datetime, AfterValidator(_as_utc)]
# Who or what asked for a change, and why. Shared by every audited change.
Source = Annotated[str, Field(min_length=1, max_length=100)]
Reason = Annotated[str, Field(min_length=1, max_length=2000)]

# The longest player action a turn or prompt preview accepts.
PLAYER_INPUT_MAX_LENGTH = 10_000
JOURNAL_TITLE_MAX_LENGTH = 200
JOURNAL_SUMMARY_MAX_LENGTH = 2000


class DomainModel(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    # Fields a model no longer has. Stored payloads written before a field was
    # retired still contain it; drop it on load instead of rejecting the payload.
    retired_fields: ClassVar[frozenset[str]] = frozenset()

    @model_validator(mode="before")
    @classmethod
    def drop_retired_fields(cls, value: Any) -> Any:
        if cls.retired_fields and isinstance(value, dict):
            return {key: item for key, item in value.items() if key not in cls.retired_fields}
        return value


class VersionedEntity(DomainModel):
    """A stored entity with its own ID and schema version."""

    id: UUID = Field(default_factory=uuid4)
    schema_version: int = SCHEMA_VERSION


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

    retired_fields = frozenset({"version"})


# The server's model settings when its configuration does not set them.
DEFAULT_MODEL = "openai/gpt-4o-mini"
DEFAULT_TEMPERATURE = 0.7
DEFAULT_MAX_OUTPUT_TOKENS = 2048


class ModelSettings(DomainModel):
    """A campaign's model choices. None means "use the server's setting"; any
    value, including one equal to the server's default, is the player's choice."""

    model: str | None = Field(default=None, min_length=1, max_length=200)
    temperature: float | None = Field(default=None, ge=0, le=2)
    max_output_tokens: int | None = Field(default=None, ge=128, le=32768)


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
    imported_at: UtcDateTime | None = None
    repair_status: RepairStatus = RepairStatus.ORIGINAL
    confidence: float | None = Field(default=None, ge=0, le=1)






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
    source: Source
    reason: Reason
    created_at: UtcDateTime = Field(default_factory=utc_now)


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


class Character(VersionedEntity):
    name: str = Field(min_length=1, max_length=200)
    role: CharacterRole
    description: str = ""
    aliases: list[str] = Field(default_factory=list)
    goals: list[str] = Field(default_factory=list)
    personality: list[str] = Field(default_factory=list)
    mechanical: MechanicalState | None = None
    provenance: Provenance = Field(default_factory=Provenance)
    extensions: dict[str, Any] = Field(default_factory=dict)

    retired_fields = frozenset({"source_document_id"})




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
    created_at: UtcDateTime = Field(default_factory=utc_now)


# An NPC's feeling about someone or something, from -1.0 to 1.0.
Score = Annotated[float, Field(ge=-1, le=1)]
NonEmptyText = Annotated[str, Field(min_length=1)]


class NPCStateUpdates(DomainModel):
    """The changes an NPC state proposal may make.

    Any other field is rejected. Each field's description is also what the turn
    prompt tells the model it may send.
    """

    emotions: dict[str, Score] | None = Field(
        default=None, description="an object mapping a name to a number from -1.0 to 1.0"
    )
    relationships: dict[str, Score] | None = Field(
        default=None, description="an object mapping a name to a number from -1.0 to 1.0"
    )
    goals: list[NonEmptyText] | None = Field(
        default=None, description="a list of non-empty strings"
    )
    knowledge: list[NonEmptyText] | None = Field(
        default=None, description="a list of non-empty strings"
    )
    private_notes: list[NonEmptyText] | None = Field(
        default=None, description="a list of non-empty strings"
    )
    memory: Memory | None = Field(
        default=None,
        description=(
            '{"content": "<what the NPC remembers>", "visibility": "player" or "director"}'
        ),
    )

    @model_validator(mode="before")
    @classmethod
    def _reject_nulls(cls, data: Any) -> Any:
        # A field that is sent must hold a value; leave it out to keep it unchanged.
        if isinstance(data, dict):
            nulls = sorted(str(key) for key, value in data.items() if value is None)
            if nulls:
                raise ValueError(f"NPC update fields must not be null: {nulls}")
        return data


class Relationship(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    subject_id: UUID
    object_id: UUID
    value: float = Field(default=0, ge=-1, le=1)
    label: str = Field(default="", max_length=100)
    visibility: Visibility = Visibility.DIRECTOR
    source_turn_id: UUID | None = None
    updated_at: UtcDateTime = Field(default_factory=utc_now)


class WorldFact(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    statement: str = Field(min_length=1, max_length=2000)
    status: FactStatus = FactStatus.KNOWN
    visibility: Visibility = Visibility.DIRECTOR
    confidence: float = Field(default=1.0, ge=0, le=1)
    source_turn_id: UUID | None = None
    created_at: UtcDateTime = Field(default_factory=utc_now)


class NPCStateUpdateProposal(DomainModel):
    id: UUID = Field(default_factory=uuid4)
    updates: dict[str, Any] = Field(default_factory=dict)
    source: Source
    reason: Reason
    status: NPCProposalStatus = NPCProposalStatus.PENDING
    created_at: UtcDateTime = Field(default_factory=utc_now)


class NPCState(DomainModel):
    character_id: UUID
    emotions: dict[str, float] = Field(default_factory=dict)
    goals: list[str] = Field(default_factory=list)
    knowledge: list[str] = Field(default_factory=list)
    relationships: dict[str, float] = Field(default_factory=dict)
    relationship_records: list[Relationship] = Field(default_factory=list)
    world_facts: list[WorldFact] = Field(default_factory=list)
    private_notes: list[str] = Field(default_factory=list)
    memories: list[Memory] = Field(default_factory=list)
    update_history: list[NPCStateUpdateProposal] = Field(default_factory=list)


class BeatTransition(DomainModel):
    from_status: BeatStatus
    to_status: BeatStatus
    source: Source
    reason: Reason
    outline_version: int = Field(default=1, ge=1)
    created_at: UtcDateTime = Field(default_factory=utc_now)
    related_beat_id: UUID | None = None


class Beat(VersionedEntity):
    title: str = Field(min_length=1, max_length=200)
    objective: str = Field(min_length=1)
    status: BeatStatus = BeatStatus.PLANNED
    player_summary: str = ""
    director_notes: str = ""
    possible_outcomes: list["PossibleOutcome"] = Field(default_factory=list)
    parent_beat_id: UUID | None = None
    transition_history: list[BeatTransition] = Field(default_factory=list)
    revision_reason: str | None = None


class Scene(VersionedEntity):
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


class Act(VersionedEntity):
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
    source: Source
    reason: Reason
    version: int = Field(ge=1)
    created_at: UtcDateTime = Field(default_factory=utc_now)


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


class OutlineParameters(DomainModel):
    """How an outline should be generated."""

    mode: OutlineMode
    brief: str = Field(min_length=1, max_length=10000)
    act_count: int = Field(default=1, ge=1, le=6)
    scenes_per_act: int = Field(default=2, ge=1, le=8)
    beats_per_scene: int = Field(default=3, ge=1, le=12)
    constraints: list[str] = Field(default_factory=list)


class OutlineRequest(OutlineParameters):
    campaign_id: UUID | None = None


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

    def with_change(self, *, source: str, reason: str, **updates: Any) -> "OutlineDraft":
        """A copy with ``updates`` applied and the change recorded in its history.

        The recorded change carries the copy's version, so an update that sets
        ``version`` records the change against the new version.
        """
        updated = self.model_copy(update=updates)
        change = OutlineChange(source=source, reason=reason, version=updated.version)
        return updated.model_copy(update={"change_history": [*updated.change_history, change]})

    @model_validator(mode="after")
    def validate_hierarchy_and_version(self) -> "OutlineDraft":
        self._check_version_link()
        self._check_references()
        return self

    def _check_version_link(self) -> None:
        if self.version == 1 and self.previous_version is not None:
            raise ValueError("version 1 cannot have a previous_version")
        if self.version > 1 and self.previous_version != self.version - 1:
            raise ValueError("outline versions must link to the immediately previous version")

    def _check_references(self) -> None:
        """IDs are unique, and every act, scene and parent beat they name exists."""
        scenes = {scene.id for scene in self.scenes}
        beats = {beat.id for beat in self.beats}
        acts = {act.id for act in self.acts}
        if (len(acts), len(scenes), len(beats)) != (
            len(self.acts),
            len(self.scenes),
            len(self.beats),
        ):
            raise ValueError("outline IDs must be unique")
        if any(not scenes.issuperset(act.scene_ids) for act in self.acts):
            raise ValueError("act references a missing scene")
        if any(not beats.issuperset(scene.beat_ids) for scene in self.scenes):
            raise ValueError("scene references a missing beat")
        for beat in self.beats:
            if beat.parent_beat_id is not None and beat.parent_beat_id not in beats:
                raise ValueError("beat parent_beat_id must reference a beat in the outline")
            if beat.parent_beat_id == beat.id:
                raise ValueError("beat cannot be its own parent")


class Campaign(VersionedEntity):
    title: str = Field(min_length=1, max_length=200)
    premise: str = ""
    user_character_id: UUID
    primary_npc_id: UUID
    primary_npc_state: NPCState | None = None
    prompt_settings: CampaignPromptSettings = Field(default_factory=CampaignPromptSettings)

    # Content boundaries live in prompt_settings.content_boundaries; the act,
    # location and active-scene references were never read.
    retired_fields = frozenset({
        "boundaries", "act_ids", "location_ids", "active_act_id", "active_scene_id",
    })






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
    title: str = Field(min_length=1, max_length=JOURNAL_TITLE_MAX_LENGTH)
    summary: str = Field(min_length=1, max_length=JOURNAL_SUMMARY_MAX_LENGTH)
    event_type: str = Field(min_length=1, max_length=100)
    act_id: UUID | None = None
    scene_id: UUID | None = None
    beat_id: UUID | None = None
    created_at: UtcDateTime = Field(default_factory=utc_now)


class SessionRecap(DomainModel):
    campaign_id: UUID
    turn_ids: list[UUID] = Field(default_factory=list)
    summary: str = ""
    current_objective: str = ""
    unresolved_tensions: list[str] = Field(default_factory=list)
    journal_entries: list[JournalEntry] = Field(default_factory=list)


class Turn(VersionedEntity):
    campaign_id: UUID
    player_input: str = Field(min_length=1)
    request_fingerprint: str | None = None
    narration: str = ""
    rules_results: list[RuleCheckResult] = Field(default_factory=list)
    proposed_updates: list[TurnProposal] = Field(default_factory=list)
    outcomes: list[TurnOutcome] = Field(default_factory=list)
    applied_update_ids: list[UUID] = Field(default_factory=list)
    created_at: UtcDateTime = Field(default_factory=utc_now)


class Snapshot(VersionedEntity):
    campaign_id: UUID
    sequence: int = Field(ge=0)
    state: dict[str, Any]
    integrity_sha256: str = Field(min_length=64, max_length=64)
    created_at: UtcDateTime = Field(default_factory=utc_now)
