# Issue #581 — Shared UI pieces: searchable picker, confirm dialog, loader

## Summary

Behaviour-preserving refactor. The two model pickers are near-copies, 18 two-button confirm dialogs have drifted, and the loading/error/retry pattern repeats. Add one `SearchablePickerDialog<T>` and one `confirm(...)` helper, move every picker and confirm onto them, and keep every widget key, label and button style the tests and users see today. [Issue #581](https://github.com/mthous72/AzeRPG/issues/581)

Today: `model_picker.dart` 471 lines, `provider_model_picker.dart` 465, `server_models_dialog.dart` 188 (added by #702, a third copy of the same frame). 20 `showDialog<bool>` sites in `client/lib`.

## Implementation

### Phase 1 — Searchable picker
- **New `client/lib/screens/widgets/picker_dialog.dart`** with two pieces.
  - `PickerDialogFrame`: the 640×680 `Dialog`, padding, `CustomScrollView` with the heading, search field and note scrolling with the list (#340), the empty-search message, and the footer actions. Slots: `title`, `searchKey`, `header` (a widget under the search field), `slivers`/itemBuilder, `actions`.
  - `SearchablePickerDialog<T>`: owns the query controller and filtering. Inputs: `items`, `matches(T, query)`, `tileBuilder`, `title`, `searchKey`, `note`, optional `header`, and an optional leading "Use the default model" row (`defaultTitle`, `defaultSubtitle`, `defaultSelected`). Pops whatever the tile pops; the default row pops `''`, Cancel pops null, as today.
- **`ModelPickerDialog`** keeps its refresh state (`_list`, `_refreshing`, `_error`) and renders a `SearchablePickerDialog<OpenRouterModel>` with its refresh row as `header`. Same keys (`model-search`, tile keys) and texts. `_ModelTile` stays.
- **`ProviderModelDialog`** becomes a thin call to `SearchablePickerDialog<ModelOption>` (keys `provider-model-search`, `provider-model-<id>`). This also fixes the drift the issue names: both pickers now share the refresh-error path (#540/#608) if `ProviderModelDialog` is given a `refresh`. Out of scope unless it is a one-line pass-through; otherwise note it.
- **`ServerModelsDialog`** (#702) moves onto `PickerDialogFrame` only. It stays multi-select with its own tiles and result.

### Phase 2 — Confirm helper
- **New `confirm(BuildContext, {title, message | content, confirmLabel, cancelLabel = 'Cancel', confirmKey, cancelKey, filledConfirm = false, filledCancel = false})` → `Future<bool>`** in `client/lib/screens/widgets/confirm_dialog.dart`. Returns false for Cancel, Esc and a tap outside, like today.
- **Move each real confirm onto it, preserving per-site labels, keys and button style**: `campaign_cast_page`, `character_card_editor_view`, `character_setup_page`, `conversation_page` (both), `crash_reports_page`, `outline_review_page`, `safety_copies_page` (both), `snapshot_restore_page`, `turn_events_page`, `custom_provider_widgets` (remove), `explicit_mode_section`, `place_edit_dialogs` (both), `provider_key_controls`.
- **One-off helpers become thin wrappers** over `confirm`: `confirmDiscardChanges`, `confirmWithoutSafetyCopy`, `confirmRemovePlace` keep their names and signatures so callers do not change.
- **Not converted, because they are not two-button confirms**: the add/edit form dialogs in `custom_provider_widgets` (`_add`, `_edit`), and `resume_campaign_page` if its dialog body is a custom widget rather than text. Each stays and is listed in the PR.
- **Last, because #698 is changing it in another worktree**: `explicit_mode_section`. Convert it only after checking `origin/main`; if #698 has not merged, leave it and note it, to avoid a conflict.

### Phase 3 — Loader (not in this PR)
The loading/error/retry pattern differs per page (FutureBuilder, `_loading` flags, retry buttons, busy guards across Places, Map, Cast, Resume, Outline, Safety copies). Extracting it safely needs its own survey and design. File a follow-up issue and leave #581's third checkbox out of this change.

## Verification and completion

- No behaviour change: every existing test keeps passing unmodified, apart from import paths if a symbol moves. If a test must change, that is a finding, not a fix-up.
- Add unit tests: `SearchablePickerDialog` (search by id and by name, default row, empty-search message, Cancel pops null); `confirm` (true on confirm, false on cancel, Esc and outside tap, keys applied, filled vs text buttons); one test per wrapper helper.
- Measure and report line counts: `model_picker.dart`, `provider_model_picker.dart`, `server_models_dialog.dart` before and after, against the issue's "~200 fewer lines in the pickers". Count the confirm sites converted against the ~18 listed.
- Run `flutter pub get` first, then `pwsh tools/check.ps1` from the worktree (format, analyze, full `flutter test`). CI is off, so those results are the evidence.
- Manual: open the OpenRouter model picker (search, refresh), a non-OpenRouter provider's picker, the server picker from #702, and three confirms (remove a place, undo a turn, discard unsaved changes) on the Android phone. Left for the user.

## Decisions Made Autonomously

- **Split the loader out into a follow-up issue.** The issue's "Done when" lists only the pickers and the confirms, and the loader sites are too varied to extract without a survey. Revisit if you want it in this PR.
- **Keep each site's current button style with `filledConfirm`/`filledCancel` flags** instead of unifying them. The issue calls the drift a problem, but this is a no-behaviour-change refactor and unifying is a visible UI change. Revisit: a follow-up can drop the flags and pick one style.
- **Frame plus generic picker, not one widget for all three dialogs.** `ServerModelsDialog` is multi-select, so it shares only the frame. Revisit if a single multi-select-capable picker is wanted.
- **`explicit_mode_section` last and only if #698 has merged.** It avoids a merge conflict with the heat-level work in progress. Revisit if #698 lands first.
- **Wrappers keep their names.** `confirmDiscardChanges` and the others stay so callers and tests do not churn.

## Assumptions

No service, storage or localization change. No new dependency. Widget keys, labels and the result values (`''` for the default model, null for cancel) are part of the contract and do not change.
