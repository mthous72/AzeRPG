---
date: 2026-12-11
planner: mhouston-motzengineering
git_commit: 00ad9dda3965265b87d5a302b056510789062960
branch: feat/issue-418-story-text-size
repository: AzeRPG
issue: "#418 feat: adjust the story text size on the play screen"
research: thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md
status: draft
---

# Story text size on the play screen (#418) Implementation Plan

## Overview

Add a **Text size** control to the play screen. It scales the story text: the transcript
(narration, player turns, streaming narration, check results, continuity warnings, and the
empty-state lines) and the input line. The app bar, banners, header rows, status lines and the
control itself keep their size. The size has eight fixed steps from 80% to 200%, plus Reset. It
stacks with the system text size, is saved once per device for every campaign, and has desktop
shortcuts (Ctrl + / Ctrl = larger, Ctrl − smaller, Ctrl 0 reset). The shortcuts also work while
the input line has focus. Changes are announced to screen readers.

Paths are relative to `client/` unless stated otherwise.

## Current State Analysis

- `lib/screens/conversation_page.dart` is a `Scaffold` + `AppBar('Play')` with up to 10
  `IconButton` actions (:305-368). The body `Column` (:369-426) holds header rows, then
  `Expanded(_MessageList)` (:411), the `stateOutcomes` and `Status:` lines (:412-414), the banners,
  and `_Composer` (:422-425, class :701-730).
- Transcript text has no explicit size. Narration, player turns and streaming text are bare
  `Text` in `Card`s (`bodyMedium`, 14). `_Notice` uses `bodySmall` (:519). The `TextField` has no
  style (`bodyLarge`, 16). The theme sets only font families (`theme/storybook_theme.dart:86-172`).
- Nothing in `lib/` reads or overrides `MediaQuery` text scaling, and nothing calls
  `SemanticsService`. The only key handling is `OpenBook`'s Esc handler on `HardwareKeyboard`,
  guarded by `ModalRoute.isCurrent` (`theme/open_book.dart:255-298`).
- Device settings live in the `settings` table through `LocalDatabaseApi.putSetting/getSetting`.
  `DirectorModeStore` (`services/settings/director_mode_store.dart`) is the small-store pattern.
- `ConversationPage` is built in `main.dart:166-185` (`_openConversation`) and
  `screens/resume_campaign_page.dart:383-399`. `ResumeCampaignPage` gets each service as a field
  from `main.dart:201-217`.
- 19 test files build `ConversationPage` 34 times without any settings parameter.

## Desired End State

- The play screen shows a **Text size** button (`Icons.format_size`, tooltip `Text size`, key
  `story-text-size`) at the start of the input row, left of the input field. It opens a small
  panel: **Smaller text** (−), the current size as a percentage, **Larger text** (+), and
  **Reset text size**. Each tap changes the size at once, and the panel stays open so the player
  watches the story text change.
- The transcript and the input line render at `system scale × step`. Everything else on the
  screen renders at the system scale only.
- The step is saved under the global settings key `story_text_size` and used by every campaign
  on this device. It is not exported with a campaign and not deleted with one.
- On desktop, Ctrl + / Ctrl = / numpad + make the text larger, Ctrl − / numpad − make it
  smaller, and Ctrl 0 / numpad 0 reset it. This works while the input line has focus and while
  the panel is open. It does nothing while a dialog or another page is on top.
- Each change is announced ("Text size 125%"). On Android the panel's readout is a live region
  instead.
- On a 412×915 phone at 200%, with the system text size at 100% or 200%, and on a 320×568 phone
  at 200% with the system text size at 100%, the play screen lays out without overflow.

Verify with `pwsh tools/check.ps1` and the manual steps below.

### Key Discoveries

- **The app bar already overflows on phones** (verified with a probe widget test at 412×915,
  material_ui 1.13.0): 8 actions fit, 9 overflow by 20 px, 10 by 68 px, an 11th would make it
  116 px. The actions are a `Row(mainAxisSize: min)` in the `NavigationToolbar` trailing slot
  (`material_ui-1.13.0/lib/src/app_bar.dart:1128-1137`, `widgets/navigation_toolbar.dart:118-121`),
  so on a release build at phone width the last actions (Map, Reload) are clipped today. A new
  app-bar action would push another one off. This decides where the control goes (decision 1).
- **The body column already overflows at system text size 200% on phones when a recap is shown**
  (verified with a probe: `conversation_page.dart:369` `Column` overflows by 377 px at 412×915
  and 884 px at 320×568, with no story scaling at all). This is outside #418's scaled area and
  is not fixed here. The new layout tests avoid a recap and say so.
- **Stacking headroom** (verified with a probe that scaled the whole page, a stricter case than
  this plan): at 412×915 the page holds at an effective scale of 4.0 (system 1.0 × 4, and
  system 2.0 × 2) with a five-line draft in the input. At 320×568 it holds at system 1.0 × 2.0.
  So no extra clamp is needed on the combined scale (decision 5).
- **`TextScaler`** (`flutter/packages/flutter/lib/src/painting/text_scaler.dart`): it can be
  extended with a const constructor. `scale(double)` is the API. `textScaleFactor` is abstract
  and `@Deprecated`. Overriding it is not flagged by `flutter analyze`, but *reading*
  `base.textScaleFactor` is (`deprecated_member_use`, verified). So the override must be derived
  from `scale()`.
- **`SemanticsService.sendAnnouncement(FlutterView view, String message, TextDirection
  textDirection, {Assertiveness assertiveness})`** exists in Flutter 3.50.2
  (`semantics/semantics_service.dart:81`). `announce` is `@Deprecated` and would fail
  `check.ps1`. `WidgetTester.takeAnnouncements()` captures it (`flutter_test/lib/src/binding.dart:1662`).
- **Key dispatch** (`services/hardware_keyboard.dart:615-640, :1193-1212`): `HardwareKeyboard`
  handlers run, then the focus system's key message handler. Results are ORed, so a handler that
  returns `true` marks the event handled and the engine does not send it on to text input. A
  focused `TextField` has no bindings for `=`, `-` or `0` with Ctrl (research §4), so there is no
  conflict.
- **`OverlayPortal`/`MenuAnchor` inherit from the anchor's position.** A panel anchored inside
  the scaled area would itself be scaled. So the scale wrapper goes around the `TextField` only,
  not the whole input row (decision 3).
- `HardwareKeyboard.instance.isControlPressed` / `isAltPressed` / `isMetaPressed` exist
  (`hardware_keyboard.dart:469+`).

## What We're NOT Doing

- Not scaling the app bar, banners, header rows (recap, place, scene, character status, pacing
  prompt, recap notice), the `stateOutcomes` and `Status:` lines, the Cancel button, the cost bar
  or offline notice, or the text size panel. These are binding decisions.
- Not adding the control anywhere but the play screen, and not adding it to app settings.
- Not fixing the existing app-bar overflow on phones, or the existing body-column overflow at
  system text size 200% with a recap. Both belong with #339 (play-screen restyle; its open
  question 4 is the actions overflow). The plan's handoff notes recommend tracking them.
- Not restyling the transcript or the composer (#339), and no per-widget `fontSize` edits.
- Not exporting the setting in a campaign bundle and not deleting it with a campaign.
- Not adding Cmd shortcuts for macOS (deprecated platform, #315).
- Not adding a slider, free-form sizes, or a separate size for the input line.

## Implementation Approach

1. A pure, tested core: the step list and its larger/smaller/reset rules, a device store, and a
   `StoryTextScaler` that multiplies the ambient (possibly non-linear) system scaler.
2. On the play screen, wrap `_MessageList` and the composer's `TextField` in a `MediaQuery` whose
   `textScaler` is that stacked scaler. All `Text`, `TextField` text and hints below inherit it,
   so #339's future transcript widgets will too.
3. A `HardwareKeyboard` handler on the page, guarded by `ModalRoute.isCurrent` like `OpenBook`,
   handles the shortcuts. The control is an optional page parameter: null hides the button and
   the shortcuts, so the 34 existing test constructions do not change.

---

## Phase 1: Text size steps, store and stacked scaler

### Overview

The data and the scaling math, with unit tests. No UI changes.

### Changes Required

#### 1. Steps and store

**File**: `lib/services/settings/story_text_size_store.dart` (new)

```dart
import '../local_database.dart';

/// The story text size steps on the play screen (#418), in percent of the
/// system text size. 100 is the system size.
abstract final class StoryTextSize {
  static const steps = [80, 90, 100, 110, 125, 150, 175, 200];
  static const standard = 100;

  /// The next step up, or [percent] when it is the largest.
  static int larger(int percent) => /* next element of steps above percent, else steps.last */;

  /// The next step down, or [percent] when it is the smallest.
  static int smaller(int percent) => /* previous element below percent, else steps.first */;
}

/// The story text size on the play screen: one setting of this device,
/// used by every campaign. It is kept in the local database's settings,
/// so it survives a restart. It is not part of any campaign: an exported
/// bundle does not carry it, and deleting a campaign keeps it.
class StoryTextSizeStore {
  StoryTextSizeStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'story_text_size';

  /// The saved step. [StoryTextSize.standard] when nothing is saved, or
  /// when what is saved is not one of [StoryTextSize.steps].
  Future<int> load() async {
    final Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } on TypeError {
      return StoryTextSize.standard;
    } on FormatException {
      return StoryTextSize.standard;
    }
    return stored is int && StoryTextSize.steps.contains(stored)
        ? stored
        : StoryTextSize.standard;
  }

  /// Saves [percent], which must be one of [StoryTextSize.steps].
  Future<void> save(int percent) {
    assert(StoryTextSize.steps.contains(percent));
    return _database.putSetting(key, percent);
  }
}
```

`larger`/`smaller` take any int (a value between steps moves to the nearest step in that
direction) so they never throw.

#### 2. Stacked scaler and scale wrapper

**File**: `lib/screens/widgets/story_text_size.dart` (new)

```dart
/// The ambient text scaler, often the system's and possibly non-linear,
/// times the story text size. Each size is scaled by the system first and
/// then multiplied, so a non-linear system scaler keeps its shape.
@immutable
class StoryTextScaler extends TextScaler {
  const StoryTextScaler(this.base, this.factor);

  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  // Required by TextScaler. Derived from scale() so that base's deprecated
  // getter is not read (flutter analyze fails on deprecated_member_use).
  @override
  double get textScaleFactor => scale(_reference) / _reference;
  static const _reference = 14.0;

  @override
  bool operator ==(Object other) =>
      other is StoryTextScaler && other.base == base && other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}

/// Shows [child] at the story text size [percent] on top of the ambient
/// text scale. Always builds the same tree, so a child's state (the input
/// line's focus and text, the list's scroll position) is kept when the
/// size changes.
class StoryTextScale extends StatelessWidget {
  const StoryTextScale({required this.percent, required this.child, super.key});

  final int percent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    return MediaQuery(
        data: data.copyWith(
            textScaler: StoryTextScaler(data.textScaler, percent / 100)),
        child: child);
  }
}
```

The panel widget is added to this file in Phase 2.

#### 3. Unit tests

**File**: `test/story_text_size_test.dart` (new; Phase 2 adds widget tests to it)

Uses `MemoryDatabase` (`test/support/memory_database.dart`), so it does not open the real
database. If any test in this file ever uses `LocalDatabase`, call `useIsolatedAppStorage()` at
the top of `main()`.

- `StoryTextSize.larger`/`smaller`: every step moves to its neighbour. 200 stays 200 and 80 stays
  80. An off-step value (133) moves to 150 / 125.
- `StoryTextSizeStore`: `load()` is 100 when nothing is saved. `save(125)` then `load()` gives 125.
  Stored `'big'`, `1.25`, `133` and `null` each load as 100. The key is `story_text_size`, the same
  for every campaign.
- `StoryTextScaler`: on `TextScaler.noScaling` with factor 1.5, `scale(14) == 21`. On
  `TextScaler.linear(2)` with factor 2, `scale(16) == 64`. On a non-linear test scaler (for
  example `scale(f) => f < 20 ? f * 2 : f + 20`) with factor 1.5, `scale(10) == 30` and
  `scale(30) == 75`, which is base first, then multiplied. Equal base and factor make equal
  scalers with the same `hashCode`.

### Success Criteria

#### Automated Verification

- [x] `pwsh tools/check.ps1` passes from the worktree root (pub get, dart format, flutter analyze
      with no deprecated-member infos, flutter test).
- [x] `flutter test test/story_text_size_test.dart` passes (run in `client/`).

#### Manual Verification

- [ ] None for this phase (no UI change).

**Implementation Note**: After automated verification passes, pause for manual confirmation
before Phase 2.

---

## Phase 2: Play-screen control, scaling, shortcuts and announcements

### Overview

Wire the store into the play screen. Scale the transcript and input line, add the button and
panel, add the shortcuts and announcements, and cover it with widget tests, including phone
layouts.

### Changes Required

#### 1. Page parameter and wiring

**File**: `lib/screens/conversation_page.dart`

- Add `this.textSize` to the constructor and a field:
  ```dart
  /// Where the story text size is saved (#418). Null hides the Text size
  /// button and the shortcuts, and the story text stays at the system size.
  final StoryTextSizeStore? textSize;
  ```

**File**: `lib/services/app_services.dart`, next to `defaultPromptSettings` (:73):
```dart
/// The play screen's story text size, one setting of this device (#418).
late final StoryTextSizeStore storyTextSize = StoryTextSizeStore(database);
```

**File**: `lib/main.dart`. Pass `textSize: services.storyTextSize` in `_openConversation`
(:168-184) and to `ResumeCampaignPage` in `_openResume` (:201-217).

**File**: `lib/screens/resume_campaign_page.dart`. Add an optional
`final StoryTextSizeStore? textSize;` field with a doc comment, and pass it to `ConversationPage`
(:383-399).

#### 2. State: load, change, save, announce

**File**: `lib/screens/conversation_page.dart`, `_ConversationPageState`

```dart
int _textPercent = StoryTextSize.standard;
bool _textSizeChanged = false; // a change before load finishes wins

@override
void initState() {
  super.initState();
  ...existing...
  if (widget.textSize case final store?) {
    HardwareKeyboard.instance.addHandler(_handleKey);
    store.load().then((percent) {
      if (mounted && !_textSizeChanged) setState(() => _textPercent = percent);
    }, onError: (Object _) {}); // unreadable: keep the system size
  }
}

@override
void dispose() {
  if (widget.textSize != null) HardwareKeyboard.instance.removeHandler(_handleKey);
  ...existing...
}

/// Shows the story text at [percent], saves it and says it.
void _setTextSize(int percent) {
  _textSizeChanged = true;
  if (percent != _textPercent) {
    setState(() => _textPercent = percent);
    unawaited(widget.textSize!.save(percent).then((_) {}, onError: (Object _) {}));
  }
  _announceTextSize();
}
```

- `_announceTextSize()` calls
  `SemanticsService.sendAnnouncement(View.of(context), 'Text size $_textPercent%', Directionality.of(context))`,
  except when `defaultTargetPlatform == TargetPlatform.android`. There the panel's readout is a
  live region, because Android has deprecated announcement events (SDK doc). It announces at a
  limit too (for example Ctrl = at 200% says "Text size 200%"), so a key press is never silent.
- A failed save keeps the size for this session and shows nothing. It is a display preference,
  and a snackbar on every step would be noise.

#### 3. Shortcuts

**File**: `lib/screens/conversation_page.dart`

```dart
/// Ctrl + / Ctrl = larger, Ctrl − smaller, Ctrl 0 reset (#418), while this
/// page is the current route. A handler on the keyboard, not a Shortcuts
/// widget, as in OpenBook: it also sees keys when the input line has focus
/// or when nothing on the page has focus. A dialog or page on top makes the
/// route not current, so the keys do nothing under it.
bool _handleKey(KeyEvent event) {
  if (event is! KeyDownEvent || !mounted) return false;
  final keyboard = HardwareKeyboard.instance;
  if (!keyboard.isControlPressed || keyboard.isAltPressed || keyboard.isMetaPressed) {
    return false;
  }
  final route = ModalRoute.of(context);
  if (route != null && !route.isCurrent) return false;
  final key = event.logicalKey;
  final int? percent = switch (key) {
    _ when key == LogicalKeyboardKey.equal || key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd => StoryTextSize.larger(_textPercent),
    _ when key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract => StoryTextSize.smaller(_textPercent),
    _ when key == LogicalKeyboardKey.digit0 ||
        key == LogicalKeyboardKey.numpad0 => StoryTextSize.standard,
    _ => null,
  };
  if (percent == null) return false;
  _setTextSize(percent);
  return true;
}
```

Shift is allowed, so Ctrl+Shift+= (Ctrl +) works. Key repeats are ignored: holding the keys
changes one step.

#### 4. Scaling the story text

**File**: `lib/screens/conversation_page.dart`, `build`

- Replace `Expanded(child: _MessageList(controller: controller))` (:411) with
  `Expanded(child: StoryTextScale(percent: _textPercent, child: _MessageList(controller: controller)))`.
  This covers narration, player turns, streaming text, `_Notice` checks and warnings, and the
  empty-state lines ("What do you do?", "Your story begins…").
- Always wrap, even when `textSize` is null (percent 100), so the tree never changes shape.
- `_Composer` gets `textPercent` and an optional `textSizeButton` (`Widget?`). It wraps only its
  `TextField` in `StoryTextScale`, and puts the button (when non-null) first in the row:
  `Row[button?, SizedBox(8)?, Expanded(StoryTextScale(TextField)), SizedBox(8), Send]`.

#### 5. The button and the panel

**File**: `lib/screens/widgets/story_text_size.dart`. Add:

```dart
/// The Text size button and its panel on the play screen (#418). The panel
/// stays open while the size changes, so the player sees the story text
/// change behind it.
class StoryTextSizeButton extends StatelessWidget {
  const StoryTextSizeButton(
      {required this.percent, required this.onChanged, super.key});

  final int percent;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: [StoryTextSizePanel(percent: percent, onChanged: onChanged)],
        builder: (context, controller, _) => IconButton(
          key: const Key('story-text-size'),
          tooltip: 'Text size',
          icon: const Icon(Icons.format_size),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      );
}

/// Smaller, the size now, Larger and Reset.
class StoryTextSizePanel extends StatelessWidget { ... }
```

Panel layout: `Padding(8, Row(mainAxisSize: min, [IconButton(Icons.remove, tooltip: 'Smaller text', onPressed: percent > steps.first ? () => onChanged(smaller(percent)) : null), Semantics(liveRegion: defaultTargetPlatform == TargetPlatform.android, label: 'Text size $percent%', excludeSemantics: true, child: SizedBox(width: 56, child: Text('$percent%', key: Key('story-text-size-value'), textAlign: center))), IconButton(Icons.add, tooltip: 'Larger text', ...), TextButton(key: Key('story-text-size-reset'), onPressed: percent != 100 ? () => onChanged(100) : null, child: Text('Reset'))]))`.
Give the Reset button the semantics label "Reset text size", for example with `Semantics(label:
'Reset text size', excludeSemantics: true, button: true, ...)` or a `Tooltip`.

- These are plain buttons, not `MenuItemButton`, so a tap does not close the menu.
- The panel sits outside the scaled area: the button is outside `StoryTextScale`, so the
  panel's `OverlayPortal` inherits the unscaled `MediaQuery`.
- The button is enabled while a turn plays (`controller.busy`) and when the input is disabled:
  reading size has nothing to do with the turn.
- In the page: `textSizeButton: widget.textSize == null ? null : StoryTextSizeButton(percent: _textPercent, onChanged: _setTextSize)`.

#### 6. Widget tests

**File**: `test/story_text_size_test.dart` (extend)

A local `pumpPlay(tester, {StoryTextSizeStore? store, String campaignId = 'c', FakeTurnProvider? provider})`
helper pumps `MaterialApp(home: ConversationPage(campaignId:, cache: SecureStorageCacheStore(MemoryStorage()), streamClient: provider.client, textSize: store))`
with a provider holding one turn ("open the door" / "The door opens.") and
`pumpAndSettle()`. It reads effective sizes with
`tester.renderObject<RenderParagraph>(find.text('The door opens.')).textScaler.scale(14)`, and
for the input with `MediaQuery.textScalerOf(tester.element(find.byType(EditableText))).scale(16)`.

Tests:
1. **No store, no control**: no `Text size` tooltip. Ctrl = changes nothing (narration
   `scale(14) == 14`).
2. **Panel steps**: tap `Text size`, tap `Larger text`. The narration and the player turn scale
   by 1.1 and the readout shows `110%`. `Smaller text` twice gives 90%. Reset gives 100% and
   Reset is disabled. At 200% `Larger text` is disabled, at 80% `Smaller text` is disabled. The
   panel is still open after each tap.
3. **Only story text scales**: at 150%, `find.text('Play')` (app bar), `find.textContaining('Status:')`
   and the readout itself still scale at 1.0. A check notice and a continuity warning in the
   transcript (turn with `checks`/`warnings`) scale at 1.5. The empty-state line "What do you
   do?" (provider with no turns) scales at 1.5.
4. **Input line scales and keeps its text and focus**: type "draft", focus the field, change the
   size with Ctrl =. The field's `scale(16) == 17.6`, the text is still "draft" with no `=`
   added, and the `EditableText` still has focus.
5. **Saved per device, all campaigns**: change to 125%. `store.load()` gives 125. Pump a new page
   for campaign `other` on the same `MemoryDatabase` and it starts at 125.
6. **Stacks with the system size**: `tester.platformDispatcher.textScaleFactorTestValue = 2`
   (cleared in a tear-down) and 150%: narration `scale(14) == 42`, app bar title `scale(14) == 28`.
7. **Shortcuts**: with the input focused and with nothing focused, Ctrl+= → 110, Ctrl+Shift+= →
   125, numpad + → 150, Ctrl+− → 125, numpad − → 110, Ctrl+0 → 100, numpad 0 after a change → 100.
   Use `tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft)` and so on, releasing keys in
   reverse. Ctrl alone, Ctrl+Alt+= and Alt+= do nothing.
8. **Not under a dialog or page**: push a `MaterialPageRoute` from the page's navigator. Ctrl+=
   leaves the store at 100. Pop it, and Ctrl+= works again.
9. **Announced**: with `debugDefaultTargetPlatformOverride = TargetPlatform.windows` (reset in a
   tear-down, before the test ends), Ctrl+= gives
   `tester.takeAnnouncements()` containing `isAccessibilityAnnouncement('Text size 110%')`. At
   200%, Ctrl+= announces "Text size 200%". On Android (default), no announcement, and the
   readout's semantics node has the live-region flag
   (`tester.getSemantics(find.byKey(Key('story-text-size-value')))` matches
   `containsSemantics(isLiveRegion: true, label: 'Text size 110%')`). Use `tester.ensureSemantics()`.
10. **Labels**: `Text size`, `Smaller text`, `Larger text` and `Reset text size` are found with
    `find.bySemanticsLabel` / `find.byTooltip`.
11. **Streaming continues**: with a `StreamController` provider (pattern
    `conversation_page_test.dart:14-30, :124-147`), send a turn, add a chunk, change the size, add
    another chunk. The streaming card shows both chunks at the new scale.
12. **Phone layouts at 200%**: for (412×915, system 1.0), (412×915, system 2.0) and (320×568,
    system 1.0), at 200%, with three long turns and a five-line draft in the input:
    `tester.takeException()` is null. Set `tester.view.physicalSize`, `devicePixelRatio = 1` and
    reset both in tear-downs. Pump the page without a recap, outline or other app-bar services: the
    body column and app bar already overflow on phones without #418 (see Key Discoveries). Add a
    comment saying so.

No existing test needs to change: `textSize` is optional and defaults to null.

### Success Criteria

#### Automated Verification

- [x] `pwsh tools/check.ps1` passes from the worktree root.
- [x] `flutter test test/story_text_size_test.dart` passes.
- [x] All 19 existing play-screen test files pass unchanged (part of `check.ps1`).

#### Manual Verification

- [ ] Windows: open a campaign. The Text size button sits left of the input line. The panel
      opens, and each tap visibly resizes narration, player turns, checks and the input line, but
      not the app bar, header rows, status line or the panel.
- [ ] Windows: with the cursor in the input line, Ctrl +, Ctrl =, Ctrl − and Ctrl 0 resize, and no
      characters are typed into the field. Under the Play style dialog they do nothing.
- [ ] Restart the app and open a different campaign: the size is kept.
- [ ] Windows Narrator: a size change is spoken as "Text size N%".
- [ ] Android phone (if available) at 200% with the largest system font: the transcript and input
      remain usable. TalkBack reads the panel buttons and speaks the new size.
- [ ] Changing size while narration streams does not interrupt it. The list keeps roughly its
      place.

**Implementation Note**: After automated verification passes, pause for manual confirmation
before Phase 3.

---

## Phase 3: Docs

### Changes Required

**File**: `docs/platform-support.md`. Add a "### Story text size" section near "### Director
mode" (:407). Say what it scales and what it does not, the steps, Reset, that it stacks with the
system size, the global key `story_text_size` in the local database's settings (not exported, not
deleted with a campaign), the shortcuts and that they work in the input line, and the
announcement / Android live region. Point to `client/lib/services/settings/story_text_size_store.dart`.

**File**: `docs/design/storybook-theme.md:13`. After "Text sizes are the Material 3 defaults.",
add: "The play screen's story text (transcript and input line) can be scaled by the player
(#418) through a `MediaQuery` text scaler around those areas. Restyles must keep the transcript
and the input inside it and must not set literal font sizes that bypass it."

### Success Criteria

#### Automated Verification

- [x] `pwsh tools/check.ps1` still passes.

#### Manual Verification

- [ ] The docs match the shipped behaviour.

---

## Testing Strategy

### Unit Tests

- Step rules at both ends and off-step values. Store default, round trip, bad stored values,
  global key. Stacked scaler on linear and non-linear bases, and equality.

### Widget Tests

- Listed in Phase 2 §6: control visibility, steps, scope of scaling, input focus and text kept,
  persistence across campaigns, system stacking, every shortcut, route guard, announcements and
  live region, labels, streaming, and phone layouts.

### Manual Testing Steps

1. Windows: play a turn, open Text size, step from 80% to 200% and back with the panel open.
2. Type in the input line and use Ctrl +/−/0. Confirm no characters appear and focus stays.
3. Open Play style, press Ctrl +. Nothing changes. Close it, press Ctrl +. The size changes.
4. Restart and open another campaign. The size is kept.
5. Narrator on: hear "Text size N%".
6. Android (if available): largest system font, 200%, the layout holds, TalkBack speaks.

## Performance Considerations

A size change calls `setState` on the page, which rebuilds the `Scaffold` once. That is the
same cost as a controller notification during streaming. `StoryTextScaler` implements `==`, so
rebuilds with an unchanged size do not notify `MediaQuery` dependents.

## Migration Notes

New key only. A device with no `story_text_size` setting starts at 100%. Nothing to migrate.

## Decisions Made Autonomously

1. **Where does the control go?** (Research open question 1)
   - **Choice**: An `IconButton` (`Icons.format_size`, tooltip "Text size") at the start of the
     input row, left of the input field. Not in the app bar.
   - **Rationale**: Verified that the app bar already overflows at 412 px (9 actions overflow by
     20 px, 10 by 68 px). On a release phone build, Map and Reload are clipped today, and an 11th
     action would clip another one or itself. The input row is visible at every width, is one tap
     away, and leaves the app bar and its 7+ tooltip-based tests unchanged.
   - **Revisit if**: #339 (or a follow-up) gives the play screen an actions strip with an overflow
     menu. Then the button can move there; `StoryTextSizeButton` is self-contained.

2. **What does the panel look like?** (Research open question 2)
   - **Choice**: A `MenuAnchor` popover with Smaller (−), a percentage readout, Larger (+) and
     Reset. It stays open while the player taps, and closes on tap outside or Esc.
   - **Rationale**: No modal barrier, so the transcript stays visible and undimmed while it
     changes. `MenuAnchor` is already used (`main.dart:325`). A dialog would dim and cover the
     middle of the transcript. A bottom sheet would cover the input line being resized.
   - **Revisit if**: Users find the popover too small on phones. A bottom sheet with the same
     panel widget is a drop-in change.

3. **Steps and range** (Research open question 3)
   - **Choice**: 80, 90, 100, 110, 125, 150, 175, 200 percent, with Smaller/Larger buttons, a
     readout and Reset. No slider.
   - **Rationale**: This matches the issue's example range. The steps are finer near 100% where
     small changes matter and coarser at the top. Buttons map one-to-one to the shortcuts and are
     easier for screen readers than a slider.
   - **Revisit if**: Players want sizes between steps or above 200%. Only `StoryTextSize.steps`
     changes. The store rejects values that are not steps, so changing the list resets
     out-of-list saved values to 100.

4. **How to stack with a non-linear system `TextScaler`** (Research open question 4)
   - **Choice**: `StoryTextScaler(base, factor).scale(f) = base.scale(f) * factor`. It wraps the
     ambient scaler instead of multiplying a single factor. `textScaleFactor` is derived from
     `scale(14) / 14` because reading the base's deprecated getter fails `flutter analyze`
     (verified).
   - **Rationale**: This keeps Android 14+'s non-linear curve (big text grows less) and still
     applies the player's step uniformly.
   - **Revisit if**: Players on a non-linear system scale report steps that feel uneven.

5. **Clamp the combined scale?** (Research open question 4)
   - **Choice**: No clamp. Combined = system × step (up to 4.0 at system 200% × 200%).
   - **Rationale**: The transcript scrolls, and the input is capped at 4 lines. A probe that
     scaled the whole page held at an effective 4.0 on 412×915. A clamp would make the top steps
     do nothing for large-system-font users, with no feedback. Test 12 guards the phone layouts.
   - **Revisit if**: Test 12 fails during implementation, or real phones show the input crowding
     out the transcript. Then cap the combined scale at 3.0 with `TextScaler.clamp`-style logic in
     `StoryTextScale` and say so in the readout.

6. **What exactly scales?** (Research open question 5)
   - **Choice**: Everything inside `_MessageList` (narration, player turns, streaming, check and
     warning notices, the opening welcome and "What do you do?") and the input `TextField` (text
     and hint). The `stateOutcomes` and `Status:` lines, header rows, banners and the panel stay at
     the system size.
   - **Rationale**: This follows the binding decision (transcript plus input line only). The
     empty-state lines sit where the transcript will be. `stateOutcomes`/`Status:` are outside the
     `ListView` and read as status, not story.
   - **Revisit if**: The user wants the check summaries under the list (`stateOutcomes`) scaled
     too. Then wrap them in a second `StoryTextScale`.

7. **Storage and the null case** (Research open question 6)
   - **Choice**: A new `StoryTextSizeStore` on `LocalDatabaseApi` with the global key
     `story_text_size`, holding the int percent. It is built in `AppServices.storyTextSize` and
     passed as an optional `ConversationPage.textSize` (and through `ResumeCampaignPage`). Null
     hides the button and disables the shortcuts. It is not exported and not deleted with
     campaigns.
   - **Rationale**: This follows the `DirectorModeStore` pattern and the "null optional service
     hides its UI" convention, and keeps the 34 existing test constructions unchanged. An int
     avoids float equality issues. Reusing the string-only `cache` would mix a preference into
     the history cache.
   - **Revisit if**: The setting should travel with exported bundles, or appear in app settings.

8. **Shortcut mechanism and scope** (Research open question 7)
   - **Choice**: A `HardwareKeyboard` handler on the page, registered only when `textSize` is
     non-null and guarded by `ModalRoute.isCurrent`. It handles Ctrl with `=`/`+`/numpad + (larger),
     `-`/numpad − (smaller) and `0`/numpad 0 (reset). Shift is allowed, Alt and Meta are not,
     key-down only (no repeat). It returns true when handled. It does nothing under dialogs and
     pushed pages, and it works while the panel is open.
   - **Rationale**: This matches `OpenBook`'s proven approach. `Shortcuts` would miss keys when
     focus is at the route scope. Returning true stops the engine from passing the key on to text
     input (verified dispatch ORs handler results). `TextField` has no Ctrl+=/−/0 bindings. Ignoring
     repeats avoids racing from 80% to 200% on a held key.
   - **Revisit if**: When #339 makes the page an `OpenBook`, two handlers sit side by side. That is
     fine, but they could be merged. Revisit repeats if users expect holding to keep stepping.

9. **Announcement** (Research open question 8)
   - **Choice**: `SemanticsService.sendAnnouncement(View.of(context), 'Text size N%',
     Directionality.of(context))` on every change, including a press at a limit, on every platform
     except Android. On Android the panel readout is `Semantics(liveRegion: true)` instead.
   - **Rationale**: `sendAnnouncement` exists in Flutter 3.50.2 and `announce` is deprecated
     (verified). The SDK notes that Android deprecated announcement events and recommends live
     regions. Doing both everywhere risks double speech. Known gap: on Android, a hardware-keyboard
     shortcut with the panel closed is not spoken.
   - **Revisit if**: Testers hear double or no speech on a platform. Then switch that platform to
     the other mechanism.

10. **Ordering with #339** (Research open question 9)
    - **Choice**: Land #418 now on today's `Scaffold`. Put the scale at the area level
      (`StoryTextScale` around `_MessageList` and around the input field), not per-widget
      `fontSize`. Note the rule in `docs/design/storybook-theme.md`.
    - **Rationale**: #339 is on hold. Area-level scaling survives its transcript restyle: new
      widgets inside the wrapper inherit the scale. Only the button's position and the composer
      wrapper need to move.
    - **Revisit if**: #339 resumes before #418 merges. Then rebase and keep the wrappers around
      its new transcript and quill-line widgets.

11. **Existing phone overflows** (found while verifying)
    - **Choice**: Do not fix the app-bar overflow (already at 9+ actions on 412 px) or the
      body-column overflow at system text size 200% with a recap. The phone layout tests avoid
      both and say why.
    - **Rationale**: Both exist without #418, live outside its scaled area, and are the subject of
      #339's restyle (its open question 4). Fixing them here would widen scope and change tooltip
      finders in many tests.
    - **Revisit if**: The user wants them fixed before #339. Open a separate issue for an overflow
      menu below about 600 px and a scrollable header region.

12. **Failure handling**
    - **Choice**: A failed load keeps 100%. A failed save keeps the new size for the session.
      Neither shows a message. A change made before the saved size loads wins over the loaded
      value.
    - **Rationale**: It is a display preference, so errors should not interrupt play.
    - **Revisit if**: Saves are seen failing in practice. Then add a single snackbar.

## References

- Issue: mthous72/AzeRPG#418
- Research: `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md`
- Store pattern: `client/lib/services/settings/director_mode_store.dart`
- Key handler pattern: `client/lib/theme/open_book.dart:255-298`
- Phone/large-text test pattern: `client/test/main_menu_test.dart:22-40`
- Related: #339 research `AzeRPG.worktrees/feat-issue-339-play-screen-storybook/thoughts/shared/research/2026-12-10-issue-339-play-screen-storybook-research.md`
