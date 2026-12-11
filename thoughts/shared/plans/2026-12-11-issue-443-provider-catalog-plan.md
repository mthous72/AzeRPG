# Bundled catalog of free providers and models (#443) Plan

Second child of epic #449 (play with free inference providers). Builds on #442 (ADR-014,
`InferenceProvider` / `InferenceClient`).

## Research

- Source: [Awesome Free AI APIs](https://github.com/RitOnchain/awesome-free-ai-apis),
  `data/providers.json` (89 objects) and `data/models.json` (504 routes, 466 chat). Data is
  CC BY 4.0; code MIT. Snapshot used: commit `be44c5d` (2026-12-10), all providers verified
  2026-12-10.
- Filter outcome on that snapshot: 84 OpenAI-compatible; 6 have no `base_url`; 6 have no chat
  model (bytez, tencent-cloud-tokenhub, upstage, voyage-ai, cerebrium, replicate); beatapi and
  wallaby are `base-url-unconfirmed`; mixedbread is `not-chat`; krafton-raon has no base URL;
  amd-token-lab lists 6 chat models but every one has an empty `id`, so it has no usable model.
  **Kept: 75 providers, 394 models.** OpenRouter is among them.
- `models.json` also lists 8 `local-*` runtimes (Ollama, LM Studio, ...) with no provider
  entry: they are custom providers (#447) and are dropped.
- Only Cloudflare has `extra_setup` (`{account_id}` in `base_url`).
- Existing pattern to follow: `tools/srd/convert_srd.py` + `assets/srd/` + `SrdRulesLoader` +
  `assets/srd/LICENSE.txt` in `bundled_licenses.dart` + a `CREDITS.md` section.

## Decisions

1. **Script** `tools/providers/refresh_catalog.py` (Python 3 stdlib, like the SRD converter).
   One command: `python tools/providers/refresh_catalog.py --out client/assets/providers/free-providers.json`.
   It resolves `--ref` (default `main`) to a commit with the GitHub API and reads both files from
   raw.githubusercontent.com at that commit, so the data and the recorded commit match.
   `--cache DIR` / `--offline` as in the SRD tool.
2. **Untrusted input.** Parsed as JSON only (download capped at 4 MiB). Every field is
   type-checked; text has control and bidi characters removed, whitespace collapsed and is
   length-capped (notes 1200, others 80-300); `website`, `key_url` and `base_url` must be https
   with a valid host and no user info or port; `base_url` has no query/fragment and placeholders
   only in the path. Provider IDs, flags, dates and model IDs (printable ASCII, no spaces) are
   pattern-checked. A bad entry is skipped with a warning, never fixed by guessing.
3. **Filter** exactly as the issue says, plus: a "free chat model" must have a non-empty, valid
   ID (the ID is what a request sends). Duplicate model IDs per provider are dropped.
4. **Asset** `client/assets/providers/free-providers.json`: `{format: 1, verified, source,
   providers[]}`; `source` holds the attribution string, source and license URLs, the
   "Modified by AzeRPG" changes note and the source commit. `verified` is the newest provider
   verified date. Providers sorted by ID, models by ID, keys sorted, `indent=1`. No run date is
   written, so a refresh of an unchanged source is byte-identical and diffs stay small.
   Fields per provider as the issue lists (`card`/`phone` kept as booleans, `signup` text kept
   too); per model id, name (falls back to the ID), context (null when unknown), vision.
   Trailing `/` stripped from base URLs. ~116 KB; the test budget is 300 KiB.
5. **License** `client/assets/providers/LICENSE.txt` (attribution with link, changes notice,
   CC BY 4.0 disclaimer), registered in `bundled_licenses.dart` under the package name
   "Awesome Free AI APIs by @RitOnchain, CC BY 4.0", so it appears on Tools > Credits and
   licenses. `CREDITS.md` gets a section.
6. **Dart** `client/lib/services/provider_catalog.dart`: `ProviderCatalog`, `CatalogProvider`,
   `CatalogModel`, `ProviderTier`, and `ProviderCatalogLoader` (shared, decodes once, retries
   after a failure; same shape as `SrdRulesLoader`). Parsing is strict (`FormatException`):
   the asset is ours and a test loads it, so bad data fails the build, not the player.
7. **To `InferenceProvider`.** `CatalogProvider.toInferenceProvider({setup})`:
   - `openrouter` returns `InferenceProvider.openRouter` unchanged (key check at `/key`, cost,
     `X-Title`); the catalog only contributes facts (sign-up link, limits, notes).
   - Every other provider: `InferenceProvider(id, name, baseUrl)` with the defaults from #442,
     i.e. authenticated `GET /models` key check, `stream_options` usage, no cost, no extra
     headers. The catalog does not say whether a provider lists models, so `tinyRequest` is
     left to later per-provider overrides if a provider needs it.
   - Placeholders (`{account_id}`) are data: `setupFields` names them, `extraSetup` keeps the
     source's words. A value must match `[A-Za-z0-9_-]{1,128}`, so it cannot change the host or
     path the key is sent to; missing or bad values throw `ArgumentError`. No setup UI (#445).
8. **Provider IDs** are the source's IDs, which become the `InferenceProvider.id` used to key
   saved settings and keys in #444.

## Changes

- New: `tools/providers/refresh_catalog.py`, `client/assets/providers/free-providers.json`,
  `client/assets/providers/LICENSE.txt`, `client/lib/services/provider_catalog.dart`,
  `client/test/provider_catalog_test.dart`.
- `client/pubspec.yaml`: the two assets.
- `client/lib/services/bundled_licenses.dart`: the attribution entry.
- Tests: `bundled_licenses_test.dart` (attribution registered), `credits_page_test.dart`
  (the real attribution entry shows and opens on the credits page).
- `CREDITS.md`: the catalog section.

## Tests

- Bundled asset loads through the asset bundle (offline), is declared, sorted, https-only, has
  no excluded flags, every provider converts to an `InferenceProvider`, OpenRouter returns the
  built-in description, Cloudflare needs and validates its account ID, size budget.
- Parsing every field, plain provider defaults (model-list key check, `stream_options`, no
  cost), sign-up fallback, unnamed model, setup values cannot change host/path, rejection of
  bad data, unknown format, duplicate providers.

## Deferred

- #444 per-provider keys; #445 Providers page (shows flags, limits, sign-up links, Cloudflare
  account ID entry); #446 model picker from the catalog; #447 custom providers (the dropped
  `local-*` runtimes); #448 fallback. Anthropic-API URLs, non-chat models and web CORS remain
  out of scope.
- Per-provider quirks (a provider that needs `tinyRequest` or `StreamUsageRequest.none`) are
  not in the source data; add overrides when one is found in use.
- No automatic refresh: a maintainer runs the script and commits the diff.

## Verification

`pwsh -NoProfile -File tools/check.ps1` from the worktree root. The script was run twice (online,
then `--offline` from the cache) and gave byte-identical output.
