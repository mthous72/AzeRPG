# Future rule systems: references

Reference sources for adding rule systems beyond D&D 5e to Adventure
campaigns (epic #669) and for house rules (#670).

> **Check before use.** These links were collected for research and have not
> been reviewed. Before any rules text or data goes into AzeRPG, confirm the
> license of that exact source (CC, ORC, OGL or a community-use policy) and
> that it allows use in an AGPL-3.0 app. A community-use policy is not an
> open license. Never copy rulebook text that isn't openly licensed.

## Curated lists and multi-system archives

- **Awesome Tabletop RPGs**
  ([Zireael07/awesome-tabletop-rpgs](https://github.com/Zireael07/awesome-tabletop-rpgs)):
  the most comprehensive community-maintained directory on GitHub. It lists
  dozens of free and open-licensed System Reference Documents (SRDs) under CC,
  ORC and OGL licenses.
- **Open ttRPG Library**
  ([open-ttrpg-library](https://github.com/open-ttrpg-library)): libre
  tabletop RPG rules, formatted for version control, sharing and forking.

## Developer-ready rulesets (Markdown and JSON)

Repositories that convert official SRDs into clean, machine-readable formats,
for character sheets, rule lookups or engine data.

- **D&D 5e (2024) SRD 5.2.1**
  ([downfallx/dnd-5e-srd-markdown](https://github.com/downfallx/dnd-5e-srd-markdown)):
  the full 2024 Creative Commons ruleset, including 12 classes, 500+ spells
  and 400+ monsters, in GitHub-flavored Markdown. The fork
  [mthous72/dnd-5e-srd-markdown](https://github.com/mthous72/dnd-5e-srd-markdown)
  is the text AzeRPG's D&D 5e rules decisions are read from (2026-12-26): see
  [srd-data-sources.md](../architecture/srd-data-sources.md#rules-reference-for-decisions).
- **D&D 5e (2024) structured JSON**
  ([adkinn/srd-5.2.1](https://github.com/adkinn/srd-5.2.1)): 5.2.1 monsters
  and conditions in schema-validated JSON, with a local Model Context Protocol
  (MCP) server for rule lookups.
- **Pathfinder 2e SRD**
  ([Obsidian-TTRPG-Community/Pathfinder-2E-SRD-Markdown](https://github.com/Obsidian-TTRPG-Community/Pathfinder-2E-SRD-Markdown)):
  Paizo's Community Use rules, spells and bestiary as interlinked Markdown
  files.
- **Blades in the Dark SRD**
  ([amazingrando/blades-in-the-dark-srd-content](https://github.com/amazingrando/blades-in-the-dark-srd-content)):
  the open-licensed Forged in the Dark ruleset.

## LLM and AI game master frameworks

Projects that run tabletop rules through an LLM or AI agent. Useful for
comparing how they split work between the model and a rules engine.

- **Open Tabletop GM**
  ([Bobby-Gray/open-tabletop-gm](https://github.com/Bobby-Gray/open-tabletop-gm)):
  modular Markdown rule files (D&D 5e, PF2e, Basic Roleplaying and cyberpunk
  systems) with a Python dice-and-combat engine, for local LLMs such as
  LM Studio.
- **Diceframe**
  ([diceframe/diceframe](https://github.com/diceframe/diceframe)): a
  self-hosted AI TRPG engine with built-in D&D, Call of Cthulhu and freeform
  rulesets, plus lorebooks and state tracking.
