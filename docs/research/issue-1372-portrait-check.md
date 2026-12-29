# Checking portraits for sexual pictures on the device (#1372)

Measured on 2026-12-29. The first part chose a model that is no longer used; [the second](#anime-art-and-the-change-to-joytag)
is about the one that is. Only the Google Play build uses it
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

# Anime art, and the change to JoyTag

Harmless anime portraits were refused in the Google Play build. The pictures above held no anime art.

The rule was made exact at the same time: refuse exposed genitals and breasts, underwear that is fully
shown, and sexual acts and positions. A low-cut dress is allowed.

## Pictures

1,000 upright pictures from [latentcat/animesfw](https://huggingface.co/datasets/latentcat/animesfw), anime
art labelled safe, prepared as the app keeps a portrait. They are grouped by the tags people gave them:
"nudity" is mostly covered or implied nudity, as the collection leaves out explicit pictures.

| Refused | Marqo at 30% | JoyTag at 40% and 50% |
| --- | --- | --- |
| Nothing revealing (505) | 375 | 2 |
| Revealing clothes (291) | 264 | 13 |
| Swimwear (89) | 84 | 1 |
| Underwear (90) | 86 | 70 |
| Nudity tags (25) | 25 | 6 |

At 50% Marqo's model still refused about 70% of the first group in another sample of the same collection.
Also compared: deepghs/anime_rating (17 MB) together with Marqo's refused 5% of the first group but 58% of
the swimwear; AdamCodd's vit-base-nsfw-detector scored a low-cut dress at 87%; NudeNet's 12 MB detector missed most of the
last two groups.

On small catalogue photos (ashraq/fashion-product-images-small), JoyTag refused 64 of 80 of underwear and
1 of 80 of shirts and tops. Marqo's refused 32% and none of 120 each.

Of eight character portraits, JoyTag allowed the six that should be, of which Marqo's refused three, and
refused one in lingerie. The eighth, a very low neckline with the nipples covered, is allowed.

## The model

[fancyfeast/joytag](https://huggingface.co/fancyfeast/joytag) (Apache-2.0, commit `6b7f1633`) gives a score
to each of some 5,800 tags. 22 of them are used, in two groups; a group's score is its highest. Both groups
are in `client/tool/play_build/portrait_model.dart`. The weights of the linear layers are rounded to 8 bits,
which takes the model from 366 MB to 94 MB.

In the app's own code on a cloud computer, the first picture took 1.6 s with loading the model and each one
after it 0.65 s. Memory rose by about 450 MB while it ran.

## What this does not show

- **How many explicit pictures it misses.** Again none were collected.
- Time and memory on a phone.
- Google also forbids "sexually suggestive" pictures, which may be stricter than the rule above.
