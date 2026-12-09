from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.domain.schemas import Character

from .models import CharacterRecord


class CharacterRepository:
    def __init__(self, session: Session) -> None:
        self.session = session

    def save(self, character: Character, *, commit: bool = True) -> Character:
        self.session.merge(
            CharacterRecord(
                id=str(character.id),
                role=character.role.value,
                payload=character.model_dump(mode="json"),
            )
        )
        if commit:
            self.session.commit()
        return character

    def get(self, character_id: UUID) -> Character | None:
        record = self.session.scalar(
            select(CharacterRecord).where(CharacterRecord.id == str(character_id))
        )
        return None if record is None else Character.model_validate(record.payload)
