# ADR-027: Reports of AI Replies Go to a Small Worker on the Developer's Account

## Status

Accepted (2026-12-26). Issue [#656](https://github.com/mthous72/AzeRPG/issues/656). Narrows
[ADR-010](ADR-010-standalone-distributions.md): the app is still standalone, and this is the one
thing it can send to the developer.

## Context

Google Play requires apps that generate content with AI to let players report it "without needing to
exit the app". The app had no server and sent the developer nothing. The owner asked for the cheapest
channel (2026-12-26).

## Decision

**A Cloudflare Worker with a D1 database, on the owner's free account** (`tools/report_worker`).

- **It costs nothing.** On the free plan a day's limit makes requests fail until the next day, and
  is not billed.
- **Only on the player's action.** Nothing is sent until they press **Send report**. The form says
  what goes and for how long it is kept.
- **What it holds:** the reason, the note, the app version, the kind of device, the provider and the
  model. The reply's text only when the player ticks it. Never a key (`DiagnosticLogger.redact` runs
  on the note and the reply), a campaign or turn ID, or any other campaign text.
- **On the device first.** The latest 50 are kept in the settings table under `reply_reports`, out of
  full backups and exports. One that cannot be sent waits for the next start. Its ID is a UUID, so a
  report sent twice is stored once.
- **The Worker only takes reports.** It cannot be asked for them: the developer reads them in
  Cloudflare. It keeps known fields only, cuts long text, takes 20 reports a day from one sender and
  2,000 in all, and deletes reports after 90 days.
- **No address is kept.** Senders are counted by a salted hash that changes daily and is deleted the
  next day.
- **The address is in the app, not a secret.** Without one, reports stay on the device, and the
  Google Play bundle check fails.
- **Narrations have a flag; everything else is reported from the Reports page.** Outlines, characters
  and maps are reviewed before they are used, and have no turn to attach a report to.

## Alternatives considered

- **Email or a GitHub issue.** They leave the app.
- **Posting to GitHub or Discord from the app.** The access key would be in the app for anyone to
  take.
- **A form service.** No code to keep, but free plans stop at a monthly limit and another company
  holds the reports.

## Consequences

- The owner has to look for reports: nothing notifies them.
- The privacy policy and Google Play's Data safety form must cover reports.
- Anyone can send made-up reports to the address, within the limits.
