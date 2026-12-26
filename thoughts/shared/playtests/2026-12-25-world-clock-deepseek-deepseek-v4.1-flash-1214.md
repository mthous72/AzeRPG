# World clock playtest (#1110), deepseek/deepseek-v4.1-flash-1214

Date 2026-12-25. 3 runs of 8 scripted turns; 23 played, 1 failed.

| Turn | Player line | Fitting amounts | Runs that fit |
|---|---|---|---|
| 1 | Ari asks Edrin how his work is going. | none | 3 of 3 |
| 2 | Ari and Edrin walk the whole length of the harbour, talking about the tides. | minutes or hour | 0 of 3 |
| 3 | Ari nods and takes a sip of tea. | none | 2 of 3 |
| 4 | They ride over the pass to the lighthouse village, a long journey. | hours | 1 of 3 |
| 5 | Ari points at the inn sign and asks what it says. | none | 3 of 3 |
| 6 | Ari takes a room at the inn and sleeps through until the next morning. | hours or day | 2 of 3 |
| 7 | At breakfast, Ari asks what Edrin wants to do first. | none | 3 of 3 |
| 8 | Ari waits on the dock for a good hour until the ferry comes in. | hour | 1 of 3 |

Replies that name a part of the day other than the one before or after the turn (keyword count, to be read by hand): 9.

| Run | Turn | Proposed | Clock after | Other part named |
|---|---|---|---|---|
| 1 | 1 | none | day 1, morning | midday |
| 1 | 2 | none (unfit) | day 1, morning |  |
| 1 | 3 | none | day 1, morning | midday |
| 1 | 4 | hours | day 1, midday |  |
| 1 | 5 | none | day 1, midday |  |
| 1 | 6 | day | day 2, midday | morning |
| 1 | 7 | none | day 2, midday |  |
| 1 | 8 | none (unfit) | day 2, midday |  |
| 2 | 1 | none | day 1, morning |  |
| 2 | 2 | none (unfit) | day 1, morning | midday, night |
| 2 | 3 | none | day 1, morning | midday |
| 2 | 4 | minutes (unfit) | day 1, morning |  |
| 2 | 5 | none | day 1, morning |  |
| 2 | 6 | day | day 2, morning | midday |
| 2 | 7 | none | day 2, morning |  |
| 2 | 8 | none (unfit) | day 2, morning |  |
| 3 | 1 | none | day 1, morning | night |
| 3 | 2 | none (unfit) | day 1, morning | midday |
| 3 | 3 | failed: model_invalid_output | | |
| 3 | 4 | none (unfit) | day 1, morning |  |
| 3 | 5 | none | day 1, morning |  |
| 3 | 6 | none (unfit) | day 1, morning |  |
| 3 | 7 | none | day 1, morning | midday |
| 3 | 8 | hour | day 1, morning |  |
