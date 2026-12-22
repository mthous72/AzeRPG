# Stored-rate probe (#1007)

One warm campaign (opening and 16 turns, 7 facts), then each turn below on its own copy of it, 3 times per wording. "Stored" is a fact holding the detail's word right after its planting turn.

## ~deepseek/deepseek-pro-latest

| Turn | Stored, app | Stored, details | Facts, app | Facts, details |
|---|---|---|---|---|
| clerk-name | 0/3 | 3/3 | 0 0 0 | 3 1 1 |
| ari-promise | 3/3 | 2/3 | 2 1 1 | 2 0 2 |
| gate-password | 0/3 | 2/3 | 0 0 0 | 0 2 1 |
| edrin-secret | 3/3 | 3/3 | 2 2 2 | 3 4 3 |
| maren-debt | 0/3 | 0/3 | 0 0 0 | 0 0 0 |
| hidden-key | 0/3 | 0/3 | 0 0 0 | 0 0 0 |
| loft-50 | 2/3 | 2/3 | 0 1 2 | 2 2 1 |
| toll-50 | 2/3 | 3/3 | 0 1 2 | 2 2 1 |
| loft-100 | 0/3 | 0/3 | 0 0 0 | 0 0 0 |
| toll-100 | 0/3 | 0/3 | 0 0 0 | 0 0 0 |
| loft-200 | 0/3 | 1/3 | 0 0 0 | 1 2 0 |
| toll-200 | 0/3 | 2/3 | 0 0 0 | 1 2 0 |
| ordinary-1 | - | - | 0 0 0 | 0 0 0 |
| ordinary-2 | - | - | 0 0 0 | 0 0 0 |
| ordinary-3 | - | - | 0 0 0 | 0 0 0 |
| ordinary-4 | - | - | 0 0 1 | 0 2 1 |
| ordinary-5 | - | - | 0 0 0 | 0 0 0 |
| ordinary-6 | - | - | 0 1 0 | 0 0 0 |

- app: early details stored 6/18, depth details 4/18; per turn 0.36 facts, 0 of 42 turns at the cap, 0 rejected, 5125 prompt and 351 completion tokens, $0.137 in all.
- details: early details stored 10/18, depth details 8/18; per turn 0.79 facts, 0 of 42 turns at the cap, 0 rejected, 5216 prompt and 418 completion tokens, $0.130 in all.
