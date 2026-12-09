# Rollout Plan

```
Local → CI → Development → Staging → Android internal testing → Beta → Production
```

Use separate configuration and data stores for each environment. AzeRPG does not own or deploy an OpenRouter credential; every user supplies their own key. Apply versioned migrations before application rollout and verify backups before production changes. Each release candidate adds its backend database, device database and campaign export to `fixtures/upgrade`, and the upgrade tests check that data from every earlier fixture still loads, restores and plays (see [fixtures/upgrade/README.md](../../fixtures/upgrade/README.md)).

## First-session release gate

Before milestone exit, run `./scripts/first_session_smoke.sh` and confirm the `first-session-smoke`
CI artifact. The deterministic mock path verifies character setup, campaign creation, one streamed
turn, persistence, and reloadable history. For a local browser demo, run `./scripts/run_demo.sh`;
Chrome is the supported pre-Android target. This gate uses no production credentials and does not
require an Android build.

Native clients use OS-backed secure storage. Android uses Android Keystore-backed storage. Desktop uses the platform credential vault where available. Web storage is explicitly labeled lower security and must not claim hardware-backed protection.

Monitor generation latency, token usage, provider failures, state-validation failures, reconnects, crashes, key-validation failures, and snapshot restore failures. Redact authorization headers and key-like values from all logs and telemetry. Backend events, error codes, retention and the review checklist are in [observability.md](observability.md). Production releases require a rollback procedure and a tested recovery path.
