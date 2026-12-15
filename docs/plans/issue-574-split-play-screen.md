# Issue #574: split the play screen file

Source: December 2026 code review (R-02). Lands before #747 (play screen in the open book), per
the #339 epic.

## Scope

In scope:

- `PlayReadinessController` (`client/lib/services/conversation/play_readiness_controller.dart`), a
  `ChangeNotifier` beside `ConversationController`. It holds what decides whether the campaign can
  play:
  - the key check for the campaign's provider (#323, #446), and whether that provider is still on
    this device (#447);
  - the opening gate, `canPlay`;
  - the recheck after a new turn error;
  - the default models notice (#510): check, Use my defaults, Keep, Don't ask.
- The play screen's ~20 private widgets move to `client/lib/screens/widgets/play/`, made public:
  - `play_actions.dart`: `PlayAction`, `MoreActions`, `CappedRows`;
  - `message_list.dart`: `PlayMessageList`, `TurnActions`, `Spoken`, `StoryText`, `ThinkingLine`,
    `OpeningWelcome`, `StoryNotice`;
  - `play_dialogs.dart`: `PlayStyleDialog`, `ContentLimitsDialog`;
  - `play_banners.dart`: `ConnectBanner`, `ProviderKeyBanner`, `SessionCostBar`, `OfflineNotice`,
    `TurnProgress`, `TurnErrorBanner`, `PacingPromptCard`, `DefaultModelsNotice`;
  - `composer.dart`: `Composer`.

Out of scope: any behaviour or layout change. The Characters panel and text-size state stay in
the page state (they are view state, not readiness), and the page's actions (model, play style,
content limits, house rules, export, leave) stay in the page.

## Steps

1. Add `PlayReadinessController`. Snack text stays in the page: `useDefaults` returns the error
   message or null. `recheckConnection` returns whether play just became possible, so the page
   plays the opening it held back. Work that ends after `dispose` changes nothing.
2. `ConversationPage` state builds one controller, listens to it with the conversation
   (`Listenable.merge`), and disposes it. The old fields `_connected`, `_providerName`,
   `_providerUnknown`, `_defaultsCheck`, `_defaultsKept` and `_hadError` go.
3. Move the widgets, renamed without the underscore (`_PacingPrompt` becomes `PacingPromptCard`,
   since `PacingPrompt` is the controller's model; `_Thinking` becomes `ThinkingLine` and `_Notice`
   becomes `StoryNotice` to keep the public names specific). Each public widget takes `super.key`.

## Tests

- `test/play_readiness_controller_test.dart`, without widgets:
  - offline and without a key store nothing is checked;
  - OpenRouter with a key, without one, and with an unreadable key;
  - the campaign's own provider, named, with and without its key; an unknown provider;
  - the provider falls back to OpenRouter without a router or with unreadable settings;
  - `recheckConnection` is true only when a missing key appears;
  - a new turn error rechecks the key once;
  - a check that ends after dispose;
  - the notice: shown, not offline, Keep, Don't ask (also when its write fails), Use my defaults
    and its two failure messages.
- The existing play-screen widget tests pass unchanged (no behaviour change).

## Done when

- [x] Readiness has unit tests without widgets.
- [x] No behaviour change: the full client test suite passes without edits to existing tests.
