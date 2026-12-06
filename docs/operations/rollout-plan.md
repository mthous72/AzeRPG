# Rollout Plan

```
Local → CI → Development → Staging → Android internal testing → Beta → Production
```

Use separate configuration and data stores for each environment. Keep OpenRouter credentials in deployment secrets. Apply versioned migrations before application rollout and verify backups before production changes.

Monitor generation latency, token usage, provider failures, state-validation failures, reconnects, crashes, and snapshot restore failures. Production releases require a rollback procedure and a tested recovery path.
