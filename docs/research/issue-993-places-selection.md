# #993: places leave the prompt while the places list has room

## The rule, and what the issue got wrong

The issue said the places list "held only 12 of its 40 slots", so the cap was not what dropped places. The 40 is `maxStoryPlaces`, the limit of the story-map generator (`story_map.dart`), not of the prompt. The prompt lists at most `maxKnownPlacesInPrompt` = 12 known places (`location_prompt_text.dart`), so the list was full, not roomy. The #985 report generator printed the wrong cap ("cap 40"); fixed here.

Which 12: `placesByRelevance` takes the current place (or the one changed last), the places it is inside, the places inside it, the places it links to, then every other place, most recently changed first. A place named in the player's action or in the last turns was not promoted, unlike facts (#472, #473). An old place the player is talking about, such as the Silver Gate (planted turn 2), fell out of the list as soon as 12 newer places existed.

## The change

After the focus group, places that the turn's own text names (the facts' `inPlay`) come next, then those the last turns' text names (`sticky`), then the rest by recency. Names and aliases are matched as whole words, as for facts. Hidden places and the outline's place list are unchanged.

Code: `placesByRelevance` and `knownPlacesText` in `client/lib/engine/src/location_prompt_text.dart`, called with `inPlay` and `sticky` from `device_turn_engine.dart`.

## Result (free replay, `tool/measure/token_usage_test.dart`, report `thoughts/shared/playtests/2026-12-20-993-places-after.md`)

| Place | Left the prompt before | After |
|---|---|---|
| The Silver Gate (turn 2) | after turn 24 | kept to turn 200 |
| The Eelback Channel (turn 9) | after turn 36 | after turn 173 (it returns whenever the action or recent turns name it) |

The long fixture's next prompt now lists the places the recent turns named (the forge, Gull Point, the Silver Gate, Saltmere) ahead of ones nobody mentioned; its token count moves by 1 per prompt. A new unit test checks that a place named by the action is listed first even when 15 newer places exist, and that the last turns' places follow.

## Limits

- The replay repeats the scripted player actions, which name the same places again and again; in a real campaign a place nobody mentions for a long time still leaves the list. The search tier (#998) does not search places; adding them is a possible follow-up if play shows it matters.
- No real-model run: the change only picks which of the stored places the prompt shows.
- This changes what the model is told (which places are listed), so the player reviews it before it merges.
