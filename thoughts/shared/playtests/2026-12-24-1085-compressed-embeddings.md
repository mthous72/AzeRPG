# Compressed embedding models on the replay (#1085)

Written by `client/tool/measure/embedding_on_device.py`, on a desktop CPU.

## Other words: detail in the top 3

| Model | File MB | Turn 100 | Turn 200 | Turn 300 | Own words at 300 |
|---|---|---|---|---|---|
| bge-small-en-v1.5 | 34 | 6/14 | 6/16 | 6/16 | 12/16 |
| bge-base-en-v1.5 | 110 | 11/14 | 13/16 | 13/16 | 15/16 |
| gte-small | 34 | 8/14 | 9/16 | 9/16 | 15/16 |
| gte-base | 110 | 10/14 | 11/16 | 11/16 | 14/16 |

## Cut-off, at turn 300

30 ordinary actions that ask about nothing stored.

| Model | Cut-off | Other-word hits kept | Own-word hits kept | Lines added per ordinary action |
|---|---|---|---|---|
| bge-small-en-v1.5 | none | 6/16 | 12/16 | 2.6 |
| bge-small-en-v1.5 | 0.568 | 2/16 | 12/16 | 0.6 |
| bge-small-en-v1.5 | 0.591 | 1/16 | 12/16 | 0.3 |
| bge-small-en-v1.5 | 0.640 | 0/16 | 10/16 | 0.1 |
| bge-small-en-v1.5 | 0.685 | 0/16 | 8/16 | 0.0 |
| bge-base-en-v1.5 | none | 13/16 | 15/16 | 2.3 |
| bge-base-en-v1.5 | 0.473 | 10/16 | 15/16 | 0.7 |
| bge-base-en-v1.5 | 0.502 | 8/16 | 15/16 | 0.3 |
| bge-base-en-v1.5 | 0.515 | 6/16 | 15/16 | 0.1 |
| bge-base-en-v1.5 | 0.552 | 2/16 | 13/16 | 0.0 |
| gte-small | none | 9/16 | 15/16 | 2.1 |
| gte-small | 0.834 | 7/16 | 15/16 | 0.6 |
| gte-small | 0.846 | 3/16 | 15/16 | 0.3 |
| gte-small | 0.850 | 3/16 | 15/16 | 0.1 |
| gte-small | 0.879 | 0/16 | 10/16 | 0.0 |
| gte-base | none | 11/16 | 14/16 | 2.2 |
| gte-base | 0.819 | 10/16 | 14/16 | 0.8 |
| gte-base | 0.834 | 8/16 | 14/16 | 0.3 |
| gte-base | 0.840 | 5/16 | 14/16 | 0.1 |
| gte-base | 0.860 | 2/16 | 10/16 | 0.0 |

## Speed here (all cores)

| Model | Load s | ms a text |
|---|---|---|
| bge-small-en-v1.5 | 0.17 | 4.4 |
| bge-base-en-v1.5 | 0.32 | 8.6 |
| gte-small | 0.22 | 4.5 |
| gte-base | 0.37 | 8.4 |
