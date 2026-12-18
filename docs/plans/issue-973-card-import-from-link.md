# Issue 973: import character cards from a link

Issue [#973](https://github.com/mthous72/AzeRPG/issues/973).

## Approach

Every card import already goes through `CharacterSetupPage`, which turns a `PickedFile` (name and
bytes) into a preview with `CharacterImportService.encode` and `CampaignStore.previewCharacter`.
A link import produces the same `PickedFile`, so the parser, size limit, diagnostics, review
screen, portrait and lorebook review are reused unchanged.

- `client/lib/services/card_import/card_link_importer.dart`
  - `recognizeCardLink(text)`: the site and download for a pasted link, or a `CardLinkProblem`.
  - `CardLinkImporter.fetch(text)`: downloads with an injectable `http.Client`, a 30 s timeout
    and a streamed 20 MB cap (`CharacterImportService.maxCardFileBytes`), and returns a
    `CardLinkDownload` (the file, the link, the site). Failures throw `CardLinkException` with
    a player-facing message; no response body or exception text is ever shown.
  - One small adapter per site:

| Site | Link | Download | Result |
| --- | --- | --- | --- |
| Chub | `chub.ai`/`characterhub.org` `/characters/{creator}/{name}` or `/{creator}/{name}` | `GET api.chub.ai/api/characters/{creator}/{name}?full=true` | `node.definition` mapped to a Tavern Card V2 JSON (lorebook kept as `character_book`) |
| RisuRealm | `realm.risuai.net/character/{id}` | `GET realm.risuai.net/api/v1/download/png-v3/{id}?non_commercial=true` | PNG |
| Pygmalion | `pygmalion.chat/...{uuid}...` | `GET server.pygmalion.chat/api/export/character/{uuid}/v2` | the response's `character` object as JSON |
| AICharacterCards | `aicharactercards.com/.../{author}/{card}` | `GET aicharactercards.com/wp-json/pngapi/v1/image/{author}/{card}` | PNG |
| Any other `https` link | the link itself | `GET` | PNG (by signature) or a JSON object; anything else is "not a card" |

  JanitorAI/JannyAI, Perchance and Chub lorebook links are refused before any request with a
  message that says to download the card and import the file.

- `client/lib/screens/widgets/card_link_dialog.dart`: a dialog with one text field (paste a link)
  and Cancel / Import.
- `CharacterSetupPage`: an **Import from link** button next to **Import character card**; in the
  import-only step (#433) it sits next to **Choose another**. A new `cardLinks` parameter injects
  the importer (a default one otherwise). The link becomes `provenance.source_name`; the card
  details label that row **Link** instead of **File** when it is a link.

## Decisions made autonomously

1. **Chub blocks automated requests.** A plain `GET` of a Chub character from this machine got a
   403 "Blocked" page ("a location we do not support, ... appears automated, ... VPN"), while
   its search endpoint answered. The adapter is kept, because it works where Chub allows it, and
   a 401/403/429/451 shows "The site refused the download ... download the card from the site
   and import the file instead." There is no User-Agent spoofing or other workaround.
   *Revisit:* if Chub never works for players, drop the adapter or ask Chub for API access.
2. **The URL is stored in `source_name`.** No schema change (`Provenance` is closed and mirrored
   by the schema-parity test); the site can be read from the URL. Links longer than 300
   characters (the field's limit) are refused. *Revisit:* add `source_url` if re-fetching
   (out of scope) is built.
3. **Import-only mode no longer leaves when the first file pick is cancelled.** It stays on the
   step and offers **Choose a file** and **Import from link**, as otherwise a player in simple
   mode could never reach the link. Back still returns null, as before. *Revisit:* if the extra
   tap annoys, open the link dialog from the callers' choosers instead.
4. **Chub cards come in as JSON, with no portrait.** SillyTavern writes the avatar into a PNG; this
   app has no PNG writer and the portrait is only shown in the import-only review.
5. **Endpoints come from SillyTavern's importer** (`src/endpoints/content-manager.js`); the
   adapters are written fresh (no code copied; SillyTavern is AGPL).
6. **Tests never touch the network**: `package:http/testing.dart`'s `MockClient`.

## Acceptance criteria and evidence

| Criterion | Evidence |
| --- | --- |
| "Import from link" wherever a card file can be imported | `card_link_import_ui_test.dart` (full editor and import-only) |
| Chub, RisuRealm, Pygmalion and AICharacterCards links recognised and imported with their fields | `card_link_importer_test.dart` (recognise group, one group per site) |
| Direct `https` PNG/JSON links import | `card_link_importer_test.dart` (direct group) |
| Same parser, limits, diagnostics and review | the page feeds the download through the same path as a picked file; `card_link_import_ui_test.dart` reaches the review and saves |
| Provenance records the link | `card_link_import_ui_test.dart` (`Link:` row in details; saved `source_name`) |
| `https` only, size cap, timeout | `card_link_importer_test.dart` (limits group) |
| Plain messages for each failure, no raw text | `card_link_importer_test.dart` (problems group); `card_link_import_ui_test.dart` (refused, unsupported) |
| One small adapter per site | code structure |
| Windows and Android | pure Dart + `http`, already used on both; manual check below |

## Manual verification (person)

- [ ] Windows: paste a RisuRealm link, a Pygmalion link and an AICharacterCards link; each
      reaches the review with the right name and description.
- [ ] Windows: paste a Chub link; note whether it imports or shows the refused message.
- [ ] Android: in simple mode (Advanced features off), cancel the file picker, tap
      **Import from link**, paste a link, use the character.
- [ ] Paste a JanitorAI link: the message explains that it can't be imported from a link.
