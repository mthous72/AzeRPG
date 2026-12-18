# Issue 967: a local usage log

Issue [#967](https://github.com/mthous72/AzeRPG/issues/967). Decision record:
[ADR-024](../decisions/ADR-024-local-usage-log.md). Owner decisions (2026-12-18): on by default
with a notice at launch that has a Turn off button; one central hook; Android and Windows together.

## Scope

- `UsageLogStore` (`client/lib/services/usage/usage_log.dart`): the choice, the buffered file
  writes, the size and age limits, delete.
- `UsageRecorder` (`usage_recorder.dart`): the navigator observer and the pointer listener.
- `UsageSummary` (`usage_summary.dart`): screens, controls and three-step paths; CSV.
- UI: the home notice (`usage_log_notice.dart`), the Settings section, the paths page.
- Not in any backup or export (`CampaignBundle.backupSettings` does not list it).

## Acceptance criteria and evidence

| Criterion | Evidence |
| --- | --- |
| Tracking is on by default; a notice at launch has a Turn off button that stops it at once | `usage_log_ui_test.dart` (the notice group), `usage_log_test.dart` (the choice group) |
| A setting turns it off; a button deletes the log | `usage_log_ui_test.dart` (Settings group) |
| The log holds no typed or generated text, keys, URLs or paths | `usage_recorder_test.dart` (typing, button text), `usage_log_test.dart` (a line's fields) |
| Not in backups | `full_backup_test.dart`, `usage_log_test.dart` |
| A size and age limit | `usage_log_test.dart` (the limits group) |
| A summary shows the most common paths | `usage_log_test.dart` (the summary group), `usage_log_ui_test.dart` |
| `pwsh tools/check.ps1` passes | see the pull request |

## Manual verification (person)

- [ ] Windows: launch, see the notice, tap Turn off, tap around, confirm Settings shows the
      switch off and nothing new was recorded.
- [ ] Android: launch with the log on, use the app for a few minutes (a campaign, a turn, read
      aloud, Settings), then Settings › Show most common paths: the lists look right and have no
      names or text.
- [ ] Copy the CSV and read it: no text from a character, a prompt or a reply.
- [ ] Delete the log: the paths page says nothing is recorded.
