# Issue #1083: would meaning matching recall what the word search misses?

**Result: yes, on the replay. Asked in other words at turn 300, embeddings put the detail in the top
3 for 8 to 13 of 16 questions with all but the smallest model (5), against 0 for the keyword search.
Worth a prototype; two things must be measured before it could ship.**

Nothing in the app changed.

## Method

The replay of `memory_probes_test.dart` writes out, at turns 100, 200 and 300, what the search can
choose from (player-visible fact lines, and two-sentence passages of all but the last 8 turns) and
each recall question, in its own words and in other words (#1012). `embedding_recall.py` ranks those
candidates by cosine similarity and takes the top 3 within 100 tokens, the keyword search's limits.
A hit is a chosen line that holds the detail or its answer word. Full tables:
`thoughts/shared/playtests/2026-12-23-1083-embedding-recall.md`.

## Turn 300, detail in the top 3

| Model | Size class | Own words (of 16) | Other words (of 16) |
|---|---|---|---|
| Keyword search (today) | none | 14 | 0 |
| all-MiniLM-L6-v2 | small | 14 | 5 |
| e5-base-v2 | mid | 13 | 8 |
| bge-m3 | large | 15 | 9 |
| text-embedding-3-small | provider only | 15 | 10 |
| gte-base | mid | 15 | 12 |
| gemini-embedding-001 | provider only | 15 | 12 |
| bge-base-en-v1.5 | mid | 15 | 13 |

Counting the whole prompt, not the search alone: today's holds 3 of the 16 other-word details at
turn 300; with bge-base's matches added it would hold 14.

Embedding all 809 texts cost $0.0001 to $0.0034 a model on OpenRouter.

## Limits

- **A scripted campaign.** The filler facts are near copies of each other and the narration repeats
  40 turns, which is not what real stories look like.
- **Worst-case questions**, which share no word with what they ask after. How often players ask that
  way is still unmeasured.
- **No cut-off.** The top 3 are taken however weak they are. A real feature needs a similarity
  threshold, or it adds up to 100 tokens of unrelated lines on ordinary turns. This was not measured.
- **Recall by the model was not measured**, only whether the detail reaches the prompt.
- **Full-size models through an API.** A phone would run a quantized copy, whose quality, speed and
  memory use were not measured.
- One run; embeddings of the same text do not vary much, so no repeats were made.

## On device or through a provider

- **Provider:** little work, but only for players whose provider has embeddings, and each key goes
  only to its own provider (ADR-014). The story's text is sent once more.
- **On device:** works for everyone and offline. The mid-sized models did well, the smallest did not.
  It needs a text embedding runtime and tokenizer; the app ships `sherpa_onnx` for speech, and
  whether that can be used for this was not checked. Kokoro's memory figures (#888) show that model
  size matters on a phone.

## Recommendation

1. Keep the keyword search, which does as well on the player's own words, and add meaning matches
   only to fill what it leaves.
2. Next, measure before building: a similarity threshold on ordinary actions, and a quantized
   bge-base or gte-base on a real Android phone (size, load time, memory, time to embed a turn).
3. Try on-device first. Fall back to a provider API only if the phone numbers are poor.
