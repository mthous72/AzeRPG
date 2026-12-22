# Stored-rate probe (#1007)

One warm campaign (opening and 16 turns, 3 facts), then each turn below on its own copy of it, 5 times per wording. "Stored" is a fact holding the detail's word right after its planting turn.

## anthropic/claude-haiku-5.5

| Turn | Stored, app | Stored, details | Facts, app | Facts, details |
|---|---|---|---|---|
| clerk-name | 0/5 | 1/5 | 0 0 0 0 0 | 1 0 0 0 0 |
| ari-promise | 4/5 | 3/5 | 1 1 1 1 0 | 0 1 2 0 1 |
| gate-password | 0/5 | 5/5 | 0 0 0 0 0 | 1 1 2 2 2 |
| edrin-secret | 3/5 | 3/5 | 1 0 1 1 1 | 3 2 1 0 1 |
| maren-debt | 0/5 | 4/5 | 0 0 0 0 0 | 1 2 1 0 1 |
| hidden-key | 0/5 | 4/5 | 0 0 0 0 0 | 1 2 1 0 1 |
| loft-50 | 0/5 | 4/5 | 0 0 0 0 0 | 0 2 2 1 1 |
| toll-50 | 0/5 | 4/5 | 0 0 0 0 0 | 0 2 2 1 1 |
| loft-100 | 0/5 | 5/5 | 0 0 0 0 1 | 1 1 1 1 1 |
| toll-100 | 1/5 | 4/5 | 0 0 0 0 1 | 1 1 1 1 1 |
| loft-200 | 0/5 | 2/5 | 0 0 0 0 0 | 0 0 0 1 2 |
| toll-200 | 0/5 | 2/5 | 0 0 0 0 0 | 0 0 0 1 2 |
| ordinary-1 | - | - | 0 0 0 0 0 | 0 0 0 0 0 |
| ordinary-2 | - | - | 0 0 0 0 0 | 0 0 0 0 0 |
| ordinary-3 | - | - | 0 0 0 0 0 | 0 0 0 0 0 |
| ordinary-4 | - | - | 0 0 0 0 0 | 0 0 0 0 0 |
| ordinary-5 | - | - | 0 0 0 0 0 | 0 0 0 0 0 |
| ordinary-6 | - | - | 0 0 0 0 0 | 0 0 0 0 0 |

- app: early details stored 7/30, depth details 1/30; per turn 0.13 facts, 0 of 70 turns at the cap, 0 rejected, 6767 prompt and 299 completion tokens, $0.038 in all.
- details: early details stored 20/30, depth details 21/30; per turn 0.56 facts, 0 of 70 turns at the cap, 0 rejected, 7192 prompt and 355 completion tokens, $0.043 in all.
