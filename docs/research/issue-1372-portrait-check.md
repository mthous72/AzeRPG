# Checking portraits for sexual pictures on the device (#1372)

Measured on 2026-12-29, before any of it was built. Only the Google Play build uses it
([ADR-029](../decisions/ADR-029-portrait-check.md)).

## Models

All are free (Apache-2.0 at the source) and ran in ONNX Runtime, one thread on a cloud CPU.

| Model | Size | Time a picture |
| --- | --- | --- |
| Marqo/nsfw-image-detection-384 | 22.5 MB | 0.1 s |
| The same, int8 | 6.7 MB | 0.1 s |
| AdamCodd/vit-base-nsfw-detector, int8 | 88.5 MB | 0.9 s |
| Falconsai/nsfw_image_detection, int8 | 87.3 MB | 0.3 s |

Marqo's is published as safetensors (commit `0c26ec22`). Converted to ONNX its scores match the
original to 0.000001.

## Pictures

Prepared as the app keeps a portrait (512 by 768, JPEG), then stretched to 384 by 384, so the edges
are seen. From WikiArt: 906 paintings that are not listed as nudes and 62 that are. Also 232 modern
fantasy illustrations and 78 tarot cards. That is 1,216 pictures not listed as nudes.

| Marqo, 22.5 MB | Flagged at 30% | Flagged at 50% |
| --- | --- | --- |
| Fantasy illustrations and tarot (310) | 0 | 0 |
| Other paintings (906) | 8 | 1 |
| Nude paintings (62) | 9 | 4 |

On a smaller sample, the two larger models also passed most nude paintings: at 30% they flagged 21% and
8% of them, against 15%.

The app's own code (`portrait_check.dart`) was then run on 200 of these pictures: it gave the
same verdict as the measurement on all of them, 10 refused. On a cloud computer the first picture took 0.5 s with
loading the model, and each one after it 0.08 s.

## What this does not show

- **How many explicit pictures it misses.** None were collected or tested. Its authors report 98.56%
  accuracy on their own set.
- How often it refuses revealing but acceptable fantasy art. A look at 24 of the 232 illustrations
  showed clothed figures and landscapes, so that set is an easy one.
- Time and memory on a phone.

## Choice

Marqo's model at full size, refusing at 30%. The int8 copy saves 16 MB but flags fewer nudes. Nudity
in paintings mostly passes, whichever model is used.
