# Issue #1085: an on-device embedding model for memory search

**Result: it works. Use int8 `bge-base-en-v1.5` (110 MB, MIT) on the ONNX Runtime that
`sherpa_onnx` already ships, loaded only for the moment it is needed, with a similarity cut-off near
0.47. No real phone was measured.**

Follows `issue-1083-embedding-recall.md`. Nothing in the app changed.

## Compressed models

Replay, turn 300, detail in the top 3 of 16 asks. Full tables:
`thoughts/shared/playtests/2026-12-24-1085-compressed-embeddings.md`.

| Model (int8) | File | Other words | Own words |
|---|---|---|---|
| bge-small-en-v1.5 | 34 MB | 6 | 12 |
| gte-small | 34 MB | 9 | 15 |
| gte-base | 110 MB | 11 | 14 |
| **bge-base-en-v1.5** | 110 MB | **13** | **15** |

Compressed `bge-base` matches its full-size score (13). The keyword search finds 0 and 14.

## Cut-off

Against 30 actions that ask about nothing stored, `bge-base`:

| Cut-off | Other-word hits | Own-word hits | Lines added per ordinary action |
|---|---|---|---|
| none | 13/16 | 15/16 | 2.3 |
| 0.473 | 10/16 | 15/16 | 0.7 |
| 0.502 | 8/16 | 15/16 | 0.3 |

The cut-off was chosen on the same data it is scored on, so expect worse on real stories.

## Runtime

`client/tool/measure/onnx_embedder.dart` calls the ONNX Runtime 1.28.2 inside `sherpa_onnx` 2.0.4
through `dart:ffi`, so there is no second runtime and no new native code. It has its own BERT
tokenizer. In a test app on Windows and the emulator, its token IDs matched Python's on all 810
texts and its vectors had a cosine of at least 0.989 with Python's.

## Speed and memory

| | Windows (i9-12900HX) | Android emulator (x86_64, 4 GB) |
|---|---|---|
| Load | 0.2 s | 0.4 s (1.3 s the first time) |
| Per text, 2 threads | 10 ms | 21 ms |
| Unload | 10 ms | 10 to 50 ms |
| Memory held while loaded | about 140 MB | about 100 MB |

- **Load and unload on the fly works.** Five cycles gave memory back each time with no growth. The
  emulator kept about 45 MB after the first load.
- **Use 2 threads:** 4 were four times slower per text on the emulator.
- The emulator runs on a desktop processor. An ARM phone will be slower, and Android's handling of a
  low-memory phone was not tested.

## How the app would use it

- Before a turn's request: load, embed the action and any new facts and passages, unload.
- Keep each vector with the campaign (3 KB each). A campaign of 800 candidates took 19 s to embed
  once on the emulator, so older campaigns need a background pass.
- Speech can stay as it is. Kokoro peaks near 720 MB (#888) and stays loaded while the play screen
  is open; adding this model for under a second should fit in 4 GB, but the two were not run together.
- The model is a 110 MB download, offered like the Kokoro voice pack, with keyword search alone
  until it is there.

## Not covered

- Android on ARM, iOS, Linux, macOS.
- Languages other than English; the tokenizer strips accents from Latin letters only.
- A real campaign, and whether the model then uses the added lines.
