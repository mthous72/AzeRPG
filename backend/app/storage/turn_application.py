"""Applying a generated turn to its campaign, atomically and exactly once."""

import hashlib
import json
import logging
from typing import Any
from uuid import UUID

from sqlalchemy import update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.domain.schemas import (
    NarrativeCheckRequest,
    NPCProposalStatus,
    NPCState,
    NPCStateUpdateProposal,
    Turn,
    TurnOutcome,
)
from app.engine.npc_state import NPCStateEngine
from app.engine.rules import NarrativeCheckEngine
from app.engine.turn_errors import TurnGenerationError, invalid_update

from .models import CampaignRecord
from .repositories import CampaignRepository
from .turns import TurnImmutableError, TurnRepository

logger = logging.getLogger("azerpg.turns")

# The proposal types a turn can apply. Others are skipped and logged.
NPC_STATE_PROPOSAL = "npc_state"


def request_fingerprint(body: dict[str, Any]) -> str:
    """A digest of a turn request, ignoring its turn ID.

    Two requests with the same fingerprint ask for the same action, so a retry
    can safely replay the saved turn.
    """
    without_id = {key: value for key, value in body.items() if key != "turn_id"}
    return hashlib.sha256(json.dumps(without_id, sort_keys=True).encode()).hexdigest()


def is_same_request(stored: Turn, campaign_id: UUID, fingerprint: str, player_input: str) -> bool:
    """Whether a saved turn answers this request, so it can be replayed.

    Turns saved before fingerprints existed are matched on the player's action.
    """
    if stored.campaign_id != campaign_id:
        return False
    if stored.request_fingerprint is not None:
        return stored.request_fingerprint == fingerprint
    return stored.player_input == player_input.strip()


class TurnApplicationService:
    """Saves a generated turn and applies its NPC and rule outcomes in one commit.

    Holds the campaign's write lock while it reads and updates state, so
    concurrent turns apply to the latest campaign and never lose an update.
    """

    def __init__(
        self,
        session: Session,
        campaign_id: UUID,
        *,
        fingerprint: str,
        player_input: str,
        rule_checks: list[NarrativeCheckRequest],
    ) -> None:
        self.session = session
        self.campaign_id = campaign_id
        self.fingerprint = fingerprint
        self.player_input = player_input
        self.rule_checks = rule_checks

    def apply(self, turn: Turn) -> Turn:
        """Apply `turn`, or return the turn already saved under its ID."""
        # The lock is held until commit or rollback; release it on every
        # failure so a bad proposal cannot block later turns.
        try:
            return self._apply_locked(turn)
        except BaseException:
            self.session.rollback()
            raise

    def _apply_locked(self, turn: Turn) -> Turn:
        self.session.execute(
            update(CampaignRecord)
            .where(CampaignRecord.id == str(self.campaign_id))
            .values(id=CampaignRecord.id)
        )
        self.session.expire_all()
        turns = TurnRepository(self.session)
        stored = turns.get(turn.id)
        if stored is not None:
            # Another request with this turn ID finished first.
            self.session.rollback()
            if not is_same_request(stored, self.campaign_id, self.fingerprint, self.player_input):
                raise TurnGenerationError(
                    "This turn ID was already used for a different action.",
                    code="turn_id_conflict",
                )
            return stored

        campaigns = CampaignRepository(self.session)
        campaign = campaigns.get(self.campaign_id)
        if campaign is None:
            raise TurnGenerationError("The campaign no longer exists.", code="campaign_not_found")
        next_state, applied_update_ids = self._apply_npc_proposals(
            turn, campaign.primary_npc_state or NPCState(character_id=campaign.primary_npc_id)
        )
        rule_results = [NarrativeCheckEngine().resolve(check) for check in self.rule_checks]
        finalized = turn.model_copy(
            update={
                "applied_update_ids": applied_update_ids,
                "request_fingerprint": self.fingerprint,
                "rules_results": rule_results,
                # Validated models, so each outcome gets its id once and the
                # id is persisted; raw dicts would get a new id on every load.
                "outcomes": [
                    TurnOutcome(kind="rule_check", payload=result.model_dump(mode="json"))
                    for result in rule_results
                ],
            }
        )
        try:
            # Insert the turn first so a duplicate ID cannot commit campaign changes.
            turns.save(finalized, commit=False)
            self.session.flush()
            campaigns.save(campaign.model_copy(update={"primary_npc_state": next_state}), commit=False)
            self.session.commit()
        except (IntegrityError, TurnImmutableError) as exc:
            # A turn with this ID was saved by a concurrent request.
            self.session.rollback()
            raise TurnGenerationError(
                "This turn is already being processed. Reload to recover.",
                code="turn_in_progress",
            ) from exc
        return finalized

    @staticmethod
    def _apply_npc_proposals(turn: Turn, state: NPCState) -> tuple[NPCState, list[UUID]]:
        """The NPC state after `turn`'s proposals, and the IDs of the proposals applied.

        Each applied ID is the proposal's own, so a reader of the turn can
        match it to the entry in `proposed_updates`.
        """
        applied: list[UUID] = []
        for proposal in turn.proposed_updates:
            if proposal.type != NPC_STATE_PROPOSAL:
                logger.warning(
                    "turn proposal skipped: unsupported type %r (proposal %s, turn %s)",
                    proposal.type,
                    proposal.id,
                    turn.id,
                )
                continue
            npc_proposal = NPCStateUpdateProposal(
                id=proposal.id,
                updates=proposal.payload,
                source=proposal.source,
                reason=proposal.reason or "accepted turn outcome",
                status=NPCProposalStatus.APPROVED,
            )
            try:
                state = NPCStateEngine().apply(state, npc_proposal)
            except ValueError as exc:
                # The engine rejects an update the model was not allowed to make.
                raise invalid_update(exc) from exc
            applied.append(proposal.id)
        return state, applied
