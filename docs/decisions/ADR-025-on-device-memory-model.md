# ADR-025: An optional on-device model finds memories by meaning

Status: accepted (#1088), 2026-12-24

## Context

Memory search (#998) matches words. A detail asked about in other words is
mostly missed. Measurements are in
[#1083](../research/issue-1083-embedding-recall.md) (which models help) and
[#1085](../research/issue-1085-on-device-embeddings.md) (running one on a
device).

## Decision

- The player can download int8 `bge-base-en-v1.5` (105 MB) under
  **Settings > Memory**, on Windows and Android. Nothing is downloaded or
  changed without that.
- Lines close in meaning are **added after** the word matches, which are
  unchanged: at most 2, cosine similarity 0.47 or more, within their own
  100 tokens. Only text the word search may offer is measured, so
  director-only facts are never candidates.
- The model runs on ONNX Runtime from `sherpa_onnx`, in a background
  isolate. It is loaded for the turn's measuring and unloaded again, so it
  is not held beside the voice. Vectors are kept in
  `models/vectors/`, one file a campaign: hashes and numbers, no text. They
  are deleted with the campaign or the model, and are in no export or backup.
- A turn spends about 2 seconds measuring, plus the model's load. An older
  campaign's vectors are filled in the background. Any failure leaves the word search as it was. If
  a model load never finished (the system may have ended the app for
  memory), the model is turned off and the player is told.

## Measured

The replay, through the app's code, details that reach the prompt when the
player asks:

| Asked at turn | Own words, off | Own words, on | Other words, off | Other words, on |
|---|---|---|---|---|
| 100 (early) | 4/7 | 7/7 | 2/7 | 4/7 |
| 100 (depth) | 7/9 | 7/9 | 3/9 | 7/9 |
| 300 (early) | 4/7 | 7/7 | 2/7 | 4/7 |
| 300 (depth) | 9/12 | 9/12 | 1/12 | 8/12 |

## On the Android emulator

x86_64, 3.8 GB, profile build, 302 lines, the app's own code:

- With the voice loaded and speaking, a first turn with nothing measured took
  2.9 s and had scored 25 lines. The rest were filled in the background.
- With every line measured, a turn took 0.3 to 0.4 s, also while speaking.
- The voice and the model ran together without the system ending the app.
  The app's memory peaked near 710 MB, against about 600 MB for the voice
  alone.
- Speech made while the vectors were being filled was slower. The emulator's
  timings varied too much to say by how much.

Not tried on a real phone.

## Consequences

- With the model on, the prompt can carry up to about 100 tokens more.
- The files are fetched from Hugging Face at a pinned commit and checked
  against a fixed size and SHA-256.
- English only. Other platforms keep the word search.

## Note (2026-12-24)

Besides **Settings > Memory**, the model is offered under **Tools > Memory model** and by a banner on the home screen (#1092).
