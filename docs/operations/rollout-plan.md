# Rollout Plan

```
Local → CI → Development → Staging → Android internal testing → Beta → Production
```

Use separate configuration and data stores for each environment. AzeRPG does not own or deploy an OpenRouter credential; every user supplies their own key. Apply versioned migrations before application rollout and verify backups before production changes.

Native clients use OS-backed secure storage. Android uses Android Keystore-backed storage. Desktop uses the platform credential vault where available. Web storage is explicitly labeled lower security and must not claim hardware-backed protection.

Monitor generation latency, token usage, provider failures, state-validation failures, reconnects, crashes, key-validation failures, and snapshot restore failures. Redact authorization headers and key-like values from all logs and telemetry. Production releases require a rollback procedure and a tested recovery path.
