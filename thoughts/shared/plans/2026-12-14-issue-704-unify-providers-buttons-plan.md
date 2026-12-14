# Issue #704: unify the Providers buttons — implementation plan

Issue: https://github.com/mthous72/AzeRPG/issues/704 (GitHub issue, not Linear)

## Current state
- `client/lib/main.dart` ~L494: advanced-only `OutlinedButton` "Providers" (`home-providers`) in the main grid.
- `client/lib/main.dart` ~L503/L524/L534: "Providers" entry in the Tools menu, in both modes (#449).
- `client/lib/screens/conversation_page.dart` ~L1854, L1896: banner `TextButton` "Providers"; ~L1901 "Choose another provider".
- `client/test/main_menu_test.dart` ~L194 asserts `home-providers` exists.

## Phase 1: one home entry
- Remove the `home-providers` button from the main grid. Tools › Providers (both modes) is the single entry.
- Update `main_menu_test.dart` ~L194: assert `home-providers` is absent, and that Providers is in Tools.
- Fix the now-stale comment at main.dart L474-L475 if needed.

## Phase 2: consistent banner wording
- Banner buttons "Providers" -> "Open Providers" (keys unchanged). Banner text already says "the Providers page".
- "Choose another provider" -> "Change this campaign's provider" (keys unchanged), so it is not read as the Providers page.
- Update any test that finds these by text.

## Verification (run in `client/`)
- `dart format --set-exit-if-changed lib test`
- `flutter analyze`
- `flutter test test/main_menu_test.dart test/campaign_opening_page_test.dart test/custom_providers_page_test.dart`, then the full `flutter test`.
- Manual: advanced mode home shows no Providers button; Tools › Providers opens the page; banner buttons read as above.

## Decisions Made Autonomously
1. **Which entry stays?** Tools menu. Why: it is the only entry in simple mode and sits with Back up / Credits, keeping the main grid to play actions. Revisit if you want Providers more prominent on the cover.
2. **Banner label.** "Open Providers" rather than removing the button, because it saves a trip back home. Revisit to shorten.
3. **Rename of "Choose another provider".** "Change this campaign's provider". Revisit if you prefer another phrase.
