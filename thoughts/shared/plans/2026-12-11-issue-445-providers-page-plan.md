# Providers page with sign-up links, free limits and key setup (#445) Plan

Fourth child of epic #449 (play with free inference providers). Builds on #442 (ADR-014,
`InferenceClient`), #443 (bundled catalog, `ProviderCatalogLoader`, attribution) and #444
(per-provider keys and setup values in `SecureKeyStore`, `AppServices.clientForCatalog`).

## Research

- The OpenRouter settings page (`openrouter_settings_page.dart` +
  `OpenRouterConnectionController`) is reached from: the advanced home button
  "OpenRouter settings" (`/settings`), the simple-mode Tools menu (#435), the key step before
  the first campaign (#434, `onSaved`), and the play screen's "no key" banner. Messages such as
  `InferenceException.forStatus` ("Check it in OpenRouter settings") and the model picker name it.
- Play uses OpenRouter only. Choosing another provider is #446.
- Settings screens are `OpenBook.pages` (#335): intro on the left page, list on the right
  (`CrashReportsPage` uses `Card` + `ExpansionTile`, which this page follows).
- `url_launcher` was not a dependency. The Windows and Linux runners are not checked in:
  `tools/check.ps1` runs `flutter create --platforms=windows` before a release build, so the
  generated plugin registrants pick the plugin up. Android 11+ needs a `<queries>` entry for
  `https` VIEW intents.
- Catalog limit text uses shorthand: `RPM` (34 providers), `TPM`, `RPD`, `/minute`, `/min`,
  `/hour`, `/hr`, `/day`, `/month`.

## Decisions

> **Superseded in part by #449** (`2026-12-11-issue-449-one-providers-page-plan.md`, ADR-014
> decision 11): decisions 1-3 no longer hold. The Providers page is in Tools in both modes (and
> on the advanced home), the OpenRouter settings page and its entry points are gone, and the page
> has "Use for stories" instead of saying play uses OpenRouter.

1. **Placement.** The Providers page is a new route `/providers`, listed first in the **Tools**
   menu with **Advanced features on**. Simple mode does not show it: it plays with OpenRouter
   only, and its Tools menu keeps "OpenRouter settings". When #446 lets a campaign use
   another provider, simple mode can gain it.
2. **The OpenRouter page is kept** as it is, with all its entry points (key step, simple Tools,
   advanced home, play banner) and tests. OpenRouter is also a provider on the new page, sharing
   the same stored key (`openrouter_api_key`, #444), so a key saved before shows as "Key saved"
   on both. Replacing the page would have changed the key step and every message that says
   "OpenRouter settings"; that can come with #446.
3. **The page says play uses OpenRouter for now**, as that is true today, and that other keys are
   kept for when a provider can be chosen. No per-task choice is built (#446).
4. **Layout.** Left page: what the page is for, the play note, the "free tiers change / may use
   prompts for training, read the provider's page" note, the filters, the catalog's last-checked
   date, the CC BY attribution with the changes note and Source / License links. Right page:
   three tier headings ("Always free", "Free allowance that refills", "One-time trial"),
   providers sorted by name. Each provider is a `Card` with an `ExpansionTile`: the summary
   shows the free offer (or allowance, or limit), the key status badge, sign-up badges ("No
   card", "Card needed", "Phone needed") and the first flag warning. Opened, it shows Free
   offer, Limits, Allowance, Sign-up, every flag as a warning line, notes, **Get a key**
   (opens `key_url`, else the website) and **Website** when different, the setup fields, the
   key field and Save / Replace, Test key, Remove key.
5. **Filters** are chips: "Has a key", "No card needed", "Always free" (the permanent tier).
   They combine. Within a tier the order is by name; no separate sort.
6. **Plain wording.** `plainWording` rewrites `RPM`/`RPD`/`RPS`/`TPM`/`TPD` and `/minute`,
   `/min`, `/hour`, `/hr`, `/second`, `/sec`, `/day`, `/week`, `/month` after a word into
   "requests a minute", "tokens a day", " a day" and so on. Only whole words, so URLs and other
   text stay. Flags read as "Logs your prompts", "Limited time offer", "Free models not
   confirmed", "Free amount not published", "Terms not published"; an unknown flag is shown
   in words.
7. **Key status:** "No key", "Key saved", "Testing the key", "Key tested OK", "Key rejected",
   "Key not tested" (could not reach the provider, or setup missing). Test results are kept
   for the page's life only; saving or replacing a key, or changing setup, clears them.
8. **Controller** `ProvidersController` (`lib/services/providers_controller.dart`): loads the
   catalog, lists keys with `providersWithKeys` (no key value is read to list), reads setup values
   only for providers with setup fields, and saves / removes / tests per provider. It is given
   `clientFor` (in the app `AppServices.clientForCatalog`), so a test uses a client bound to
   that provider's key only. Clients it builds are closed after the test; OpenRouter's shared
   client is not.
9. **Setup field** (Cloudflare's account ID): one text field per placeholder, labelled from the
   field name ("Account ID"), with the catalog's `extra_setup` text as help, and its own Save
   button. Bad values are refused with a plain message. Testing without it says "Save the
   account ID first" and sends nothing. Removing the key removes the setup values (#444).
10. **Remove asks first** (a dialog with Keep / Remove), as a key lost by accident was #389.
11. **Links** open with `url_launcher` (`LaunchMode.externalApplication`). When nothing can open
    the link, it is copied to the clipboard with a message, as the OpenRouter page does. The page
    takes a `LinkOpener` so tests use a fake. `url_launcher` is BSD-3-Clause (flutter/packages);
    Flutter's license page collects it like the other packages, so no bundled-license entry is
    needed.
12. **Android:** a `<queries>` intent for `android.intent.action.VIEW` with `https` in the
    manifest.

## Changes

- New `client/lib/screens/providers_page.dart`, `client/lib/services/providers_controller.dart`,
  `client/test/providers_page_test.dart`.
- `client/lib/main.dart`: `/providers` route, `_ProvidersRoute` owning the controller, Tools entry
  with Advanced features on.
- `client/pubspec.yaml` / `pubspec.lock`: `url_launcher`.
- `client/android/app/src/main/AndroidManifest.xml`: the `https` VIEW query.
- `client/test/main_menu_test.dart`: Providers is in the advanced Tools menu and opens the page,
  where a saved OpenRouter key shows as saved without any key being read; simple Tools does
  not list it.

## Tests

`providers_page_test.dart`: tier grouping and order, badges and flag warnings, plain wording,
date and attribution (and the License link), each filter and their combination, Get a key
(fake opener), the copy fallback, save / test OK / rejected / unreachable / replace / remove
(other keys untouched), Keep in the remove dialog, Cloudflare's account ID (missing, invalid,
saved, then the test client gets the account's URL), a saved account ID prefilled, and the
issue's "done when" with the bundled catalog (find Groq, open its sign-up page, paste, test,
ready; OpenRouter's existing key shows saved). Missed taps are fatal: every tap is made visible
first. Stores are in memory; no browser, secure storage or `%APPDATA%` is touched.

## Deferred

- #446 choose a provider and model per campaign and task (then the play note changes, simple
  mode may show the page, and the OpenRouter page may become OpenRouter's entry in this list).
- #447 custom providers, #448 fallback and rate-limit messages.
- Remembering "Key tested OK" across app restarts.

## Manual test

1. Windows: Tools > tick Advanced features > Tools > Providers. Find Groq under "Always free",
   open it, press **Get a key**: the browser opens console.groq.com. Paste a key, Save key,
   Test key: the badge reads "Key tested OK".
2. Cloudflare Workers AI: Test key without an account ID says to save it first; save the
   account ID, test again.
3. Remove key > Keep leaves it; Remove deletes it. OpenRouter's key, saved before, shows
   "Key saved" and still plays a turn.
4. Android 11+ device: same as step 1; **Get a key** must open the browser (the `<queries>`
   entry). Without a browser, the link is copied with a message.

## Verification

`pwsh -NoProfile -File tools/check.ps1` from the worktree root.
