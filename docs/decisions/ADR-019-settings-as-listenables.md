# ADR-019: Settings Are Passed as Listenables

## Status

Accepted (2026-12-16). Issue [#578](https://github.com/mthous72/AzeRPG/issues/578).

## Context

The client mixed three styles: `ChangeNotifier` stores, values copied when a page opened
(`advancedFeatures.isOn`), and plain `setState`. Only the main menu listened to
`AdvancedFeaturesStore`, so a screen that was already open kept the mode it opened with.

## Decision

- A setting that can change while screens are open is a `ChangeNotifier` store, and the screen
  is built inside a `ListenableBuilder` on it. Pages keep taking a plain value (for example
  `advancedFeatures`); the route builder re-supplies it when the store changes. Pages stay easy
  to test with a fixed value.
- `main.dart` builds menu-opened routes with `_followingAdvanced`; `PlayServices` takes an
  optional `advancedSettings` store and wraps the play screen the same way.
- Never copy `store.isOn` into a long-lived field. Read it in a builder, or listen to the store.
- A page that loads data in `initState` according to the setting (Campaign settings) gets a new
  state per mode (`ValueKey`), so its stored defaults are loaded for the mode shown. Unsaved
  edits on it are dropped when the mode changes.
- Controllers for a page's own loading state stay `ChangeNotifier`s; `setState` stays for purely
  local widget state.

## Consequences

Turning Advanced on or off updates the screens left open under the menu. New settings follow the
same pattern.
