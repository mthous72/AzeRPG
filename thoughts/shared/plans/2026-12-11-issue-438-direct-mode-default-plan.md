# Release builds use direct mode by default (#438) Implementation Plan

## Overview

A build made with no `AZERPG_PROVIDER_MODE` define should play with a real model when it is a
release (or profile) build, and stay offline when it is a debug build, which is what
`flutter run`, `flutter test` and the integration tests make. The define still wins when it is
given. Part of the Simple mode epic (#440); this is its last MVP ticket.

## Current State Analysis

From `thoughts/shared/research/2026-12-11-issue-438-direct-mode-default-research.md`:

- `configuredProviderMode = String.fromEnvironment('AZERPG_PROVIDER_MODE', defaultValue: 'offline')`
  (`client/lib/services/provider_mode.dart:20-23`); `ProviderMode.parse` maps `direct` to direct
  and anything else to offline (`:13-17`).
- The only reader is `AppServices.configured` (`client/lib/services/app_services.dart:49-53`),
  used by `startApp()` (`client/lib/main.dart:47`) and `AzeRpgApp(localDatabase:)` (`main.dart:116-117`).
- `tools/check.ps1 -Release` already passes `--dart-define=AZERPG_PROVIDER_MODE=direct` by
  default (`:57-58`, `:201`, `:262`, `:319`, `:325`, Linux via `build_linux.sh:14`, `:46`). So the
  artifacts pilots get are already direct; the gap is every **bare** release build
  (`flutter build windows|apk|appbundle|linux --release`, as in `docs/platform-support.md:768`
  and the reference-only workflows), which is offline today.
- Tests never pass the define. Seven unit-test sites and two integration-test sites pump
  `AzeRpgApp(localDatabase:)` and so take the default; everything else passes a mode explicitly.
  `flutter test` and `flutter test integration_test` build in debug mode.
- Nothing in `client/` branches on `kDebugMode`/`kReleaseMode` today.

## Desired End State

- No define + debug build (`flutter run`, `flutter test`, `flutter test integration_test`) →
  `offline`.
- No define + release or profile build (`flutter build ... --release`, `flutter run --release`,
  `--profile`) → `direct`.
- `--dart-define=AZERPG_PROVIDER_MODE=offline|direct` → that mode in any build; any other
  non-blank value → `offline`, as today (ADR-010).
- `tools/check.ps1` behaves exactly as today (still passes the define), and its integration-test
  step pins `offline` explicitly.
- README, `docs/platform-support.md`, the testing and release docs, check.ps1's help and ADR-013
  explain both modes, the default by build type, and how to choose.

Verify: `pwsh -NoProfile -File tools/check.ps1` passes, with the new unit tests asserting the
resolution table and that `flutter test` itself resolves to offline.

### Key Discoveries:
- One choke point: `AppServices.configured` (`app_services.dart:49-53`); changing what it
  resolves changes every build path at once.
- `flutter test` is always a debug build, so keying the default on `kDebugMode` keeps tests
  offline with no flag and no change to any test that pumps the full app.
- check.ps1 runs from the current checkout but builds an arbitrary `-Ref` (e.g.
  `origin/release/pilot`, rollback tags) that may predate this change; its explicit define keeps
  those builds direct (`check.ps1:201`, `release-and-rollback.md:52-56`).
- `package:flutter/foundation.dart` is already imported in `lib/` (e.g. `lib/services/bundled_licenses.dart:6`).

## What We're NOT Doing

- No new provider modes, no renaming of `direct`/`offline` or of `AZERPG_PROVIDER_MODE`.
- No change to what direct mode talks to (OpenRouter today); generalising direct to other
  providers is #442–#448 (epic #449).
- No change to the quality gate's `flutter test` invocation, the decoy/isolation setup, or
  `tools/build_linux.sh`.
- No edits to `.github/workflows/` (kept for reference, not run); their bare release builds
  simply become direct, which is what they should be.
- No new ADR; ADR-013 is amended instead.
- No change to `release-recovery-smoke.md`'s explicit `--dart-define=...=direct` command (still
  correct, now redundant).

## Implementation Approach

Make the compile-time define's default empty and resolve the mode in one pure, testable function
that takes the define's value and whether this is a debug build. `AppServices.configured` passes
`kDebugMode`. Keep check.ps1 passing the define explicitly, and pin offline for its integration
tests. Then update the docs. (Implementer: per the global CLAUDE.md, read the Motz SOP
`Development_Best_Practices.md` before editing code; flag, don't follow, anything .NET-specific
that conflicts with this Flutter repo's conventions.)

## Phase 1: Resolve the mode by build type

### Overview
Code, tests and check.ps1. After this phase a bare release build is direct and every test is
still offline.

### Changes Required:

#### 1. Provider mode resolution
**File**: `client/lib/services/provider_mode.dart`
**Changes**: empty define default; add `resolve`; add `configuredMode`; update doc comments
(the file comment should say the default depends on the build type).

```dart
import 'package:flutter/foundation.dart' show kDebugMode;

/// Where campaigns are stored and where turns are generated.
///
/// Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`. With
/// no define, release and profile builds are direct and debug builds, which
/// include `flutter test`, are offline (#438).
enum ProviderMode {
  offline,
  direct;

  static ProviderMode parse(String value) => ...; // unchanged

  /// The mode a build runs in: [defined] when it is given, otherwise offline
  /// for a [debugBuild] and direct for a release or profile build (#438).
  static ProviderMode resolve(String defined, {required bool debugBuild}) =>
      defined.trim().isEmpty
          ? (debugBuild ? ProviderMode.offline : ProviderMode.direct)
          : parse(defined);
}

/// `--dart-define=AZERPG_PROVIDER_MODE`, empty when the build did not set it.
const configuredProviderMode = String.fromEnvironment('AZERPG_PROVIDER_MODE');

/// The mode this build runs in.
final configuredMode =
    ProviderMode.resolve(configuredProviderMode, debugBuild: kDebugMode);
```

#### 2. App services
**File**: `client/lib/services/app_services.dart`
**Changes**: `AppServices.configured` uses `mode: configuredMode` (`:49-53`); its doc comment
says "the mode this build resolves to (see `ProviderMode.resolve`)".

#### 3. Tests
**File**: `client/test/provider_modes_test.dart`
**Changes**: keep the `parse` test (rename to "provider mode parsing: unknown names are offline").
Add:
- "with no define, debug builds are offline and release builds direct (#438)":
  `resolve('', debugBuild: true) == offline`; `resolve('', debugBuild: false) == direct`;
  `resolve('  ', debugBuild: false) == direct`; `resolve('offline', debugBuild: false) == offline`;
  `resolve('direct', debugBuild: true) == direct`; `resolve('backend', debugBuild: false) == offline`.
- "flutter test runs offline (#438)": `expect(kDebugMode, isTrue)`,
  `expect(configuredProviderMode, isEmpty)`, `expect(configuredMode, ProviderMode.offline)`.

**File**: `client/test/app_services_test.dart`
**Changes**: one test: `AppServices.configured(database: MemoryDatabase())` has
`mode == ProviderMode.offline` under `flutter test`; `addTearDown(services.close)`.

#### 4. Quality gate and release script
**File**: `tools/check.ps1`
**Changes**:
- Keep `-ProviderMode` (default `direct`) and `$modeDefine` on every release build unchanged.
- Windows integration tests (`:299`): `Invoke-Native flutter test integration_test -d windows --dart-define=AZERPG_PROVIDER_MODE=offline`.
- Help text (`:26-28`): say that a build without the define is direct in release and offline in
  debug (#438), that the script still passes the define so `-ProviderMode` and older refs (such
  as `release/pilot`) build as asked, and that the integration tests are pinned offline.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh -NoProfile -File tools/check.ps1` (format, analyze, `flutter test` with the decoy check)
- [x] New `provider_modes_test.dart` and `app_services_test.dart` cases pass inside that run
- [x] `git grep -n "defaultValue: 'offline'" client/lib` finds nothing

#### Manual Verification:
- [ ] `cd client; flutter build windows --release` (no define), run the exe on a profile with no key: **New campaign** shows **Connect OpenRouter**, and the play screen has no "placeholder text" banner
- [ ] `flutter run -d windows` (debug, no define): **New campaign** goes straight to creation and the play screen shows the offline placeholder banner
- [ ] Optional, if the release prerequisites are set up: `pwsh tools/check.ps1 -Release -SkipQuality` builds and the Windows integration tests pass offline

**Implementation Note**: After completing this phase and all automated verification passes,
pause here for manual confirmation from the human that the manual testing was successful before
proceeding to the next phase.

---

## Phase 2: Docs

### Overview
Explain both modes, the default by build type, and how to choose one, wherever the modes are
described.

### Changes Required:

#### 1. README
**File**: `README.md`
**Changes**: mode table (`:117-124`): `offline` row "Default for debug builds: `flutter run`,
`flutter test` and the integration tests"; `direct` row "Default for release and profile
builds". Below it: "With no define, the build type decides. Pass
`--dart-define=AZERPG_PROVIDER_MODE=offline` for an offline release build (what
`-ProviderMode offline` does) or `=direct` to play from a debug run." Keep the `:89` command (a
debug run still needs the define to play) and add a trailing comment saying so. Keep the
"any other mode name is read as `offline`" sentence.

#### 2. Platform support
**File**: `docs/platform-support.md`
**Changes**:
- "Provider modes" (`:12-31`): same table change and paragraph; drop "(default)" from offline.
  Say `tools/check.ps1 -Release` still passes `direct` explicitly (#323, #438).
- "Desktop builds" table (`:768`): note that `flutter build windows --release` plays in direct
  mode; add `--dart-define=AZERPG_PROVIDER_MODE=offline` for an offline build.
- "Desktop offline smoke" (`:818-848`): the smoke is a debug build, so offline; check.ps1 also
  passes the offline define.

#### 3. Testing and release docs
**File**: `docs/operations/testing-strategy.md` (`:19-21`): `flutter test` is a debug build, so
the app's configured mode is offline with no flag; `client/test/provider_modes_test.dart`
guards it; direct-mode tests construct services with an explicit mode and a `MockClient`.
**File**: `docs/operations/release-and-rollback.md` ("The pilot branch", `:48-58`): a sentence
that `tools/check.ps1 -Release` passes the provider mode explicitly, so refs from before #438,
such as `release/pilot`, still build in direct mode; a bare `flutter build --release` of such a
ref would be offline.

#### 4. ADR-013
**File**: `docs/decisions/ADR-013-simple-mode.md`
**Changes**: decision 7: append "Release and profile builds default to `direct`, debug builds
and tests to `offline`; the `AZERPG_PROVIDER_MODE` define overrides (#438)." Follow-up line
`:121` → "#438: release builds default to direct mode; offline stays for tests, demos and debug
runs (done)." Consequences: one bullet that a bare `flutter build ... --release` now needs an
OpenRouter key to play, and the offline test build needs the define.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate still passes: `pwsh -NoProfile -File tools/check.ps1`
- [x] `git grep -n "offline\` (default)" README.md docs` finds nothing

#### Manual Verification:
- [ ] README and platform-support each state both modes, the default per build type, and the two ways to choose (define, `-ProviderMode`)

---

## Testing Strategy

### Unit Tests:
- `ProviderMode.resolve` table: blank/whitespace × debug/release, explicit values win, unknown → offline.
- Under `flutter test`: `configuredProviderMode` is empty and `configuredMode` and
  `AppServices.configured(...).mode` are offline.

### Integration Tests:
- Unchanged tests; check.ps1 pins `--dart-define=AZERPG_PROVIDER_MODE=offline` for them.

### Manual Testing Steps:
1. Bare `flutter build windows --release`; launch with no key; New campaign → Connect OpenRouter.
2. `flutter run -d windows`; New campaign → creation; play shows the placeholder banner.
3. `flutter run -d windows --release --dart-define=AZERPG_PROVIDER_MODE=offline`; placeholder banner shown.

## Performance Considerations

None: one top-level `final` evaluated once at startup.

## Migration Notes

No data change. Players on check.ps1-built releases see no difference (already direct). Anyone
running a bare release build they made themselves now needs a key; the offline test build is
`-ProviderMode offline` or the define.

## Overlap with epic #449 (free inference providers, #442–#448)

- **#442** lists `provider_mode.dart` and will make direct mean "any OpenAI-compatible
  provider". This plan adds only a provider-agnostic `resolve`/`configuredMode` and keeps
  `direct` and the define name, so #442 can change what direct talks to without touching the
  default logic. Expect small textual conflicts in `provider_mode.dart` doc comments,
  `app_services.dart:49-53`, and the README/platform-support mode tables; #438 lands first.
- **ADR number clash:** #442 and #449 say "Write ADR-013, multiple inference providers", but
  ADR-013 is Simple mode. This plan creates no ADR, so the providers ADR should be **ADR-014**;
  note this on #442 when that work starts.
- **#434/#444:** the key step reads `keyStore.hasOpenRouterKey()`; with this change it appears
  in every bare release build. #444's per-provider store must keep that check (or its successor)
  working; no code here touches the key store.
- **#443** keeps the catalog bundled and offline, so offline mode and `flutter test` stay
  network-free after it; no conflict.
- Docs wording keeps "OpenRouter" in the `direct` rows (true today); #442/#445 will reword them.

## Decisions Made Autonomously

1. **Q: Change the default in code, or only pass/document the define in scripts?** — **Choice:**
   change the code default: no define → `direct` unless `kDebugMode`, via a pure
   `ProviderMode.resolve(defined, debugBuild:)`. **Rationale:** check.ps1 already passes
   `direct`, so a script-only fix would change nothing; the acceptance criterion is "a release
   build made with no extra flags", and `flutter test`/integration tests are always debug builds,
   so they stay offline with no flag and no test edits. **Revisit if:** tests ever run in profile
   or release mode, or Flutter changes `kDebugMode` semantics for `flutter test`.
2. **Q: Profile builds direct or offline?** — **Choice:** direct (keyed on `!kDebugMode`, not
   `kReleaseMode`). **Rationale:** profile builds exist to reproduce release behaviour (the
   release doc sends pilots' problems to "a debug or profile build"); they should play like
   release. **Revisit if:** someone needs offline profiling; they can pass the define.
3. **Q: Keep check.ps1 passing `AZERPG_PROVIDER_MODE`?** — **Choice:** yes, unchanged, default
   `direct`. **Rationale:** it builds arbitrary refs (`release/pilot`, rollback tags) that predate
   #438 and would otherwise be offline; it also keeps `-ProviderMode offline` working.
   **Revisit if:** every buildable ref contains #438 and the pilot branch is gone.
4. **Q: Pin offline in tests explicitly?** — **Choice:** pin it in check.ps1's
   `flutter test integration_test` call; rely on debug for `flutter test` and guard it with a unit
   test asserting `configuredMode == offline`. **Rationale:** the integration tests run right
   after a release build and are documented as "always offline"; the unit guard makes any drift
   fail the gate. Adding a define to the quality gate's `flutter test` would not change behaviour.
   **Revisit if:** the guard test proves brittle for developers who pass defines locally.
5. **Q: An explicit unknown value (typo)?** — **Choice:** stays `offline` via `parse`; only a
   blank value follows the build type. **Rationale:** keeps ADR-010's rule ("any other mode name,
   including `backend`, is offline") and fails safe (no network). **Revisit if:** a typo ships an
   offline release; then make check.ps1's `ValidateSet` the guard (already there).
6. **Q: New ADR?** — **Choice:** no; amend ADR-013 decision 7, follow-up and consequences.
   **Rationale:** ADR-013 already tracks #438, and leaving ADR-014 free avoids clashing with
   #442's planned providers ADR. **Revisit if:** the providers ADR wants to own provider-mode
   defaults.
7. **Q: Docs wording for `direct` with #442 coming?** — **Choice:** keep "OpenRouter" (accurate
   today) and change only the default/choice wording. **Rationale:** minimises churn and
   conflicts with #442/#445, which will reword those rows. **Revisit if:** #442 merges first.
8. **Q: Edit the reference-only GitHub workflows or `release-recovery-smoke.md`?** — **Choice:**
   no. **Rationale:** workflows are not run and now build direct by default, which is correct; the
   smoke command's explicit `direct` define stays valid. **Revisit if:** CI is turned back on.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/438 (epic #440; related #251, #252; epic #449)
- Research: `thoughts/shared/research/2026-12-11-issue-438-direct-mode-default-research.md`
- Earlier: #323 (`0c15d7d`) made check.ps1 release builds direct; #434 key step plan
  `thoughts/shared/plans/2026-12-11-issue-434-key-before-campaign-plan.md`
- `client/lib/services/provider_mode.dart:4-23`, `client/lib/services/app_services.dart:49-53`,
  `tools/check.ps1:26-28`, `:57-58`, `:201`, `:299`
