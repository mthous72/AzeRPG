# M8 interactive map art

These design references use the [M7 storybook art](../README.md) as their visual base. They were made for the map and Places work (#350, #349).

- [Portrait map concept](portrait-map.png) shows the left spine, parchment, routes, and discovery states.
- [Core glyph master](core-glyphs.png) contains region, settlement, building, room, wilderness, and other.
- [Building glyph master](building-glyphs.png) contains castle, manor, house, inn, and tavern.
- [Sliced glyphs](glyphs/) contain 11 transparent PNGs at each density. Each logical 24 px canvas has 24, 48, and 72 px variants.
- [24 px review](phone-markers-24px.png) and [32 px review](phone-markers-32px.png) show the glyphs on M7 parchment. Building silhouettes separate more clearly at 32 logical px. Keep names visible because the inn and tavern signs are hard to distinguish at 24 px.

Run `bash docs/art/m8/slice-glyphs.sh` with ImageMagick installed to rebuild the glyphs from the preserved source sheets. These files are design references. The app's map draws labels, routes and discovery states from campaign data.

The concepts and glyph masters were generated for AzeRPG on December 10, 2026 using OpenAI Image Generation in Codex. ImageMagick was used for slicing, opacity cleanup, and resizing. [OpenAI Terms of Use](https://openai.com/policies/terms-of-use/#content)
