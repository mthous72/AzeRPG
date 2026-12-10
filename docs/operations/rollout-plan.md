# Rollout Plan

```
Local → CI → Development → Staging → Android internal testing → Beta → Production
```

Use separate configuration and data stores for each environment. AzeRPG does not own or deploy an OpenRouter credential; every user supplies their own key. The app upgrades its own database on startup. Each release candidate adds its device database and campaign export to `fixtures/upgrade`, and the upgrade tests check that data from every earlier fixture still loads, restores and plays (see [fixtures/upgrade/README.md](../../fixtures/upgrade/README.md)).

## First-session release gate

Before milestone exit, run the offline integration tests on a desktop build
(`flutter test integration_test -d windows`, or `-d macos`; see
[Desktop smoke automation](../platform-support.md)). They cover first launch, an offline campaign,
a turn interrupted and recovered across a relaunch, and a snapshot restore. They use no
credentials and no network. The backend's first-session smoke script was removed with the backend
in #304.

Native clients use OS-backed secure storage. Android uses Android Keystore-backed storage. Desktop uses the platform credential vault where available. There is no web build (ADR-010).

Monitor generation latency, token usage, provider failures, state-validation failures, reconnects, crashes, key-validation failures, and snapshot restore failures. Redact authorization headers and key-like values from all logs and telemetry. The app's events, categories, retention and the review checklist are in [observability.md](observability.md). Production releases require a rollback procedure and a tested recovery path: [release-and-rollback.md](release-and-rollback.md) covers how pilots report problems, when to roll back, and how to put the previous build back without losing campaigns.
