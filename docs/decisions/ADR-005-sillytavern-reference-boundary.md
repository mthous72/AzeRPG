# ADR-005: SillyTavern Reference and Compatibility Boundary

## Status

Accepted

The reference and licensing boundary stands. The FastAPI backend it names is superseded by [ADR-010](ADR-010-standalone-distributions.md): AzeRPG is now the Flutter client with its on-device engine ([ADR-009](ADR-009-engine-on-device.md)).

## Decision

Use SillyTavern as a reference implementation and compatibility target for character cards, lorebooks, prompt/context concepts, presets, and message-history behavior. Do not use SillyTavern as an application dependency or copy its implementation into AzeRPG.

AzeRPG remains a purpose-built FastAPI campaign engine with a Flutter client.

## Compatibility targets

Prioritize compatibility with:

- Character-card JSON conventions.
- Embedded PNG character-card metadata.
- Markdown character-card content where practical.
- Lorebook-like contextual entries.
- Model and generation preset concepts.
- Relevant conversation and message metadata.

Imported content must pass through AzeRPG normalization, validation, and repair rather than being trusted as native engine state.

## Licensing and implementation boundary

SillyTavern is an AGPL-3.0 JavaScript/Node.js project. AzeRPG will not copy source code or create a runtime dependency on it. Any future code reuse requires an explicit license review before adoption.

Format compatibility and behavioral inspiration do not by themselves require copying implementation.

## Consequences

- The importer must tolerate multiple card formats and preserve unknown fields.
- AzeRPG may intentionally diverge from SillyTavern where campaign structure, rules, privacy, or UX require it.
- Compatibility tests should use sanitized fixtures and document the source format they represent.
- SX-5 content remains separately versioned and loaded by AzeRPG's context engine.

## Notes

- 2026-12-12 (#356): embedded lorebooks (`character_book`) and the World Info entry shape are
  read for places from the format alone; no SillyTavern code was used. The lorebook fixtures in
  `fixtures/character_cards/` were written for AzeRPG.
- 2026-12-12 (#474): the entries that are not places are imported as lore: campaign world facts
  triggered by the entry's name and plain keywords only. SillyTavern's activation settings
  (secondary keys, selective logic, regular expression keys, order, position, depth, probability,
  recursion, scan depth and token budget) are read past and ignored; `constant` is kept, as an
  always-known (pinned) fact. AzeRPG's own engine decides what is sent, as before.
- 2026-12-15 (#357): standalone World Info files are imported into a campaign from the Places
  page, read with the same entry reader and the same rules: format only, no SillyTavern code.
  The sanitized fixture in `fixtures/lorebooks/` was written for AzeRPG and its README documents
  the World Info format.
