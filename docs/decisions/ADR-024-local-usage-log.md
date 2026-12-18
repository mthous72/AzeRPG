# ADR-024: A Local Usage Log to Find the Common Path

## Status

Accepted (2026-12-18). Issue [#967](https://github.com/mthous72/AzeRPG/issues/967); follows the
UX audit in #934.

## Context

The owner is simplifying the interface and wants to see which screens and controls they use most,
to shorten the common path. Nothing in the app measured that. The app has no telemetry (ADR-010)
and must not gain any: no server, nothing leaves the device.

## Decision

**A local log, on by default, announced at every launch and removable.**

- **On by default** (owner decision, 2026-12-18). The home screen shows a notice at every launch
  while it is on: what it records, that it stays on the device, and a **Turn off** button, so it
  can be stopped at startup without opening Settings. **Keep on** hides the notice until the next
  launch. Settings has the switch and **Delete the log**.
- **One central hook, not a call at each control.** A `NavigatorObserver` records screens and
  dialogs (by widget type name). One global pointer listener records taps: on pointer-down it
  hit-tests, walks the element tree to the widget under the finger and names the control by type,
  string key and icon; on pointer-up, if it was a tap (no drag, under 600 ms), it records it. A new
  control is covered without anyone remembering to add a call. A control without a key is
  recorded by its type and icon, which is coarser. Adding a `Key('...')` improves it.
- **Never content.** A line has no text: no control labels (a button can carry a character's
  name), no typed text, no values, no paths or URLs. A text field is a `TextField` tap.
- **Setting values are not logged.** The issue also listed "setting changes (the name and the new
  value)". A toggle is recorded as a tap on its keyed control; its new value is not. Values are
  per-setting data that need their own redaction rules, and the common path does not need them.
- **A file, not the database.** `usage_log.jsonl` in the app-support folder, append-only, buffered
  (25 lines or 10 seconds) so there is no cost on the UI path. Being outside the database keeps it
  out of backups and exports by construction. It is bounded to 1 MiB (the oldest half goes) and
  90 days.
- **Android and Windows together**, as both run the same Dart code.

## Alternatives considered

- **A call at each control or screen.** Misses controls and rots as the UI changes.
- **Reading button text.** Easier to read in a summary, but a button can carry a name or other
  content. A key or an icon is enough to tell controls apart.
- **Off by default.** The owner is the tester and wants the data from the first launch.
- **Sending it somewhere.** Rejected: the app has no server and the log may only be shared by the
  player copying it out.

## Consequences

- Every launch shows a notice while the log is on; the owner can turn it off in one tap.
- Taps on controls built from raw `GestureDetector`s with no key show only as `Tap`.
- The screen name is a widget's type name, so a rename of a page class changes the name in new
  events. That is acceptable for a rolling 90-day log.
- A release build keeps type names unless built with `--obfuscate`; this one does not.
- The device checks (Android and Windows) are manual: see the plan.
