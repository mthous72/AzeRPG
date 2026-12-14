# Issue #702 — Pick models from the server's list in the custom provider dialog

## Summary

In the custom provider dialog, **Get models from the server** appends every listed model ID to the "Model IDs, one per line" box. Replace that with a picker the player searches, ticks and sets a default in. The text box stays as the source of truth, for servers with no model list and for typed IDs. [Issue #702](https://github.com/mthous72/AzeRPG/issues/702)

## Implementation

- **New dialog `ServerModelsDialog`** in `client/lib/screens/widgets/custom_provider_widgets.dart` (or a sibling file if it grows). Inputs: the fetched IDs, the IDs currently in the box, and the current default (first line). It shows a search field, a count line, and a `CheckboxListTile` per ID. A star button on a ticked row makes it the default. Search, count and the 640-wide scrolling layout follow `ModelPickerDialog` in `model_picker.dart` so it fits a phone at large text (#340). Do not reuse `ModelPickerDialog`: it is single-select, OpenRouter-priced and pops on tap. Folding both into one widget is #581's job.
- **Result.** Pops an ordered `List<String>`: the default first, then the other ticked IDs in server order. Cancel pops null and leaves the box untouched.
- **Initial state.** IDs already in the box start ticked, and the first stays the default. IDs only the server lists start unticked. With an empty box, nothing is ticked and the first tick becomes the default. Typed IDs the server does not list stay in the box and show in the dialog as ticked rows marked "not on the server", so applying the dialog never silently drops them.
- **Apply.** `_fetchModels` keeps its fetch and error handling. On success with at least one ID it opens the dialog, then writes the returned list to `_models.text`, one per line. `_fetched` becomes "Chose N of M models from the server. The first is the default." An empty server list keeps the current "listed 0 models" text and opens no dialog.
- **Provide a way back.** Rename the button label to **Choose models from the server** and keep the key `custom-fetch-models`. Tapping it again reopens the picker with the current box contents ticked.
- **Layout and a11y.** Rows have 48dp targets, a visible focus state, and semantic labels such as "Default model" on the star. No colour is the only signal for a ticked or default row.

## Verification and completion

- Update `client/test/custom_providers_page_test.dart`: fetch opens the picker; search filters; ticking and the default star write the box in the right order; Cancel leaves the box unchanged; typed IDs absent from the server survive; an empty server list opens no dialog; a fetch error shows the existing error and no dialog; the re-open path pre-ticks current IDs. Add a phone-size, large-text widget test for the dialog.
- Run `pwsh tools/check.ps1` from the worktree (format, `flutter analyze`, full `flutter test`). CI is off, so these local results are the evidence.
- Manual check on the Android phone against LM Studio over Tailscale: fetch, search, pick two models, set the second as default, save, and confirm the campaign model picker shows both. Left for the user.

## Decisions Made Autonomously

- **Multi-select in one dialog, not a single-select picker.** The dialog saves a list of models with a default, so one tap-to-pop picker would not fit. Revisit if single-model providers are the norm.
- **Server-only IDs start unticked.** LM Studio can list dozens of models, and pre-ticking them recreates the cleanup problem the issue describes. Revisit if players expect "everything on" by default.
- **Own widget rather than reusing `ModelPickerDialog` or waiting on #581.** The existing picker is single-select and OpenRouter-shaped. Revisit once #581 lands a shared searchable picker.
- **The text box stays.** It is the only input for servers without a model list, and `saveCustom` already takes its text. No service or storage change.

## Assumptions

No change to `fetchCustomModels`, `saveCustom`, the model router, or storage. No new dependency.
