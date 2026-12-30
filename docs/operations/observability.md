# Observability

The app writes its diagnostics as one JSON object per log line, through `DiagnosticLogger` (`client/lib/services/diagnostic_logger.dart`). Each line has `level`, `logger` (`azerpg.client`) and either `message` or `event`, and goes to the platform log through `dart:developer` (`flutter logs`, or the IDE's debug console). This page lists the events you can rely on, what each field means, what is never logged, and what to review.

Every distribution is standalone (ADR-010): there is no AzeRPG server, so there are no server logs. The Python backend and its logging were removed in #304.

## Correlation

Each turn gets a request ID, made on the device. It is logged with the turn's event, and when a turn fails the player sees it after the message, as `(Request <id>)`. Ask players to quote that ID: it finds the turn's line in the log they share.

## `turn_stream`

One per turn, in both provider modes, logged when the turn ends.

| Field | Meaning |
|---|---|
| `request_id` | The ID made on the device for this turn. |
| `operation` | `turn`. |
| `provider_mode` | `direct` or `offline`. |
| `model` | The model the turn asked for, in direct mode. Empty offline and for a replayed turn. |
| `provider` | The provider ID the turn played on, in direct mode: the campaign's, or its backup's after a switch (#448). Never a key. |
| `outcome` | `ok`, `error`, `timeout` (the stream went quiet for longer than the idle timeout) or `cancelled` (the page stopped listening: the player pressed Cancel, left, or the page's own time limit ran out; `category` is `turn_aborted` when Stop closed a running request, #526). |
| `category` | Empty when `outcome` is `ok`; see [Categories](#categories). |
| `http_status` | OpenRouter's status in direct mode, if one arrived. |
| `attempt` | 1 for the first try of a turn; 2 or more when the player retried the same turn in this session. |
| `retry` | `true` when `attempt` is above 1. |
| `replayed` | `true` in direct mode when a retry found the turn already saved and replayed it without a request. |
| `chunks` | Text chunks the player was shown. |
| `activity_events` | How many `TurnActivity` events the turn sent (#520): signs the model was still working, such as reasoning, with no story text for 5 seconds. Not counted in `chunks`. Always 0 in offline mode. |
| `beat_advanced` | `true` when the turn finished the campaign's active beat. Always `false` in offline mode. |
| `beat_proposals_rejected` | How many of the model's beat proposals the engine refused. The turn is saved all the same. |
| `proposal_envelopes_rejected` | How many of the model's proposals, of any type, were left out because their envelope was malformed (such as a `reason` over 1,000 characters) or held a number that cannot be stored, such as `1e999` (#519). The turn is saved all the same. |
| `npc_proposals_rejected` | How many of the model's NPC state proposals the engine refused, such as one with an unknown field or a score outside -1 to 1 (#519). Each is dropped whole; the others are applied. The turn is saved all the same. |
| `facts_recorded` | How many memory, relationship and world fact proposals the engine applied. Always 0 in offline mode. |
| `fact_proposals_rejected` | How many of the model's fact proposals the engine refused. The turn is saved all the same. |
| `continuity_warnings` | How many continuity warnings the turn was saved with, the engine's and the model's. Always 0 in offline mode. |
| `continuity_warnings_rejected` | How many of the model's continuity warnings the engine refused. |
| `places_created` | How many places the turn's location proposals created. Always 0 in offline mode. |
| `places_updated` | How many known places the turn changed, revealed ones included. Always 0 in offline mode. |
| `location_proposals_rejected` | How many of the model's location proposals the engine refused. The turn is saved all the same. |
| `location_parts_dropped` | How many parts of applied location proposals the engine left out: an alias another place has, a parent or link it could not use, or a field or value it does not know. |
| `location_contradictions` | How many proposed links pointed another way than the map's. The map is kept. |
| `moved` | `true` when the turn changed the campaign's current place. Always `false` in offline mode. |
| `move_proposals_rejected` | How many of the model's move proposals the engine refused. The turn is saved all the same. |
| `reply_format` | Where the reply's JSON was: `structured` (the reply was the JSON object), `structured_after_text` (a short text came before it and was hidden from the player), `text_then_structured` (longer story text came before it, on its own line: the text is the narration and the JSON was hidden, #653) or `plain` (no JSON object, so no proposals). Offline turns are `structured`. Empty for a replayed turn. |
| `reply_repairs` | What the reply needed to be read, comma-joined, or empty: see [Repair words](#repair-words). |
| `reply_problem` | Why the reply could not be read, or empty: `not_json` (the object does not decode), `cut_off` (it never closes), `no_narration` (no narration text), `proposals_not_a_list`, `proposal_not_an_object` or `proposals_in_narration` (the proposals were written inside the story text, #1162). The turn then fails with `model_invalid_output`. |
| `proposals_read` | How many proposals the reply held, of any type. |
| `location_proposals_read` | How many of them were location proposals. |
| `move_proposals_read` | How many of them were move proposals. |
| `unknown_proposal_types` | Proposal types the engine does not know, as short lower-case words (anything else is `other`), at most five, comma-joined. Empty when there were none. |
| `location_rejection_reasons` | Why location proposals were refused: the engine's fixed words, joined with `; `, such as `it names no place`. Never the model's text. |
| `location_drop_reasons` | Why parts of applied location proposals were left out, the same way, such as `kind is not one the engine knows`. |
| `location_repairs` | What the location proposals needed to be read, comma-joined: see [Repair words](#repair-words). |
| `relationship_status_rejection_reason` | Why a change of what the two of a relationship campaign are to each other was refused (#1146), such as `the feeling is too cold for it`; null when none was. |
| `move_rejection_reasons` | Why move proposals were refused, the same way, such as `no known place has that name`. |
| `move_repairs` | What the move proposals needed to be read, comma-joined: see [Repair words](#repair-words). |
| `check_rolled` | `true` when a narrative check was rolled for the turn. Always `false` in offline mode. |
| `check_decision_unreadable` | `true` when the model's answer on whether a check is needed could not be read. The turn is then played without a check. |
| `check_cut_off` | `true` when a request on whether a check is needed was cut off at its output token limit (#517). A cut-off reply that can be read is used. Always `false` in offline mode. |
| `check_retried` | `true` when that cut-off reply could not be read, so the question was asked once more with a larger output limit (#517). When the retry cannot be read either, `check_decision_unreadable` is `true` and the turn is played without a check. |
| `check_provider`, `check_model` | The provider ID and model that request was last sent to, which a campaign may name for itself; null when none was sent. |
| `mechanical_applied` | How many hit point and condition changes the engine applied. Always 0 in offline mode. |
| `mechanical_rejected` | How many hit point and condition proposals the engine refused. The turn is saved all the same. |
| `mechanical_rejection_reasons` | Why mechanical proposals were refused, each as the change type and the engine's fixed words, joined with `; `, such as `item_lost: the character does not have it`. A change type the engine does not know is `other`. Never the model's text, a name, an item or a number (#916). |
| `npc_rejection_reasons` | Why NPC state proposals were refused, the same way. An NPC update the engine cannot read as a valid change is `not a valid change`. |
| `fact_rejection_reasons` | Why memory, relationship and world fact proposals were refused, the same way, such as `it is already recorded`. |
| `cast_activity_rejection_reasons` | Why cast activity proposals were refused, the same way, such as `it names no other NPC of the campaign` (#923). |
| `encounter` | The kind of random encounter rolled this turn: `creature`, `foes`, `hazard`, `sign`, `traveller` or `discovery`. Empty when there was none or the option is off. |
| `foes` | How many foes are still up in the fight after the turn (#1081). 0 when there is no fight. |
| `attacks_rolled` | How many attacks the engine rolled this turn (#1081). |
| `inspiration_given` | How many Bardic Inspiration dice were given this turn (#1086). |
| `concentration` | What happened to spells that need concentration this turn, as fixed words: `cast`, `refused`, `kept`, `broken`, `released`, `resisted` (its targets all saved) or `over` (#1134). Empty when nothing did. No spell is named. |
| `held_bonuses_rolled` | How many held dice, such as Bardic Inspiration, the engine rolled for a check, an attack or a save (#1086). |
| `fight_ended` | Why a fight ended this turn: `no foe left`, `the story ended it`, `the scene is safe` or `nothing more happened`. Empty when none did. |
| `fight_rejection_reasons` | Why proposals about a fight were refused, as fixed phrases such as `it names no foe still fighting`. |
| `hazards_set` | How many traps and hazards the turn set (#1128). |
| `hazard_met` | How the action met a kept hazard and what came of it, as fixed words such as `triggers: sprung` or `searches: unchanged`. `unset: sprung` for one nobody had set, which the model described. `ignored` for an answer the engine could not use, empty when it met none. |
| `hazard_rejection_reasons` | Why proposals of a hazard were refused, as fixed phrases such as `a hazard has no name`. |
| `features_set` | How many locks and secrets the turn set (#1128). |
| `features_opened` | How many kept locks the story opened itself, such as when a guard does. |
| `feature_tried` | How the action tried a kept lock or secret and what came of it, as fixed words such as `opens: unchanged`, `unlocks: open`, `unlocks: no key` or `searches: found`. `ignored` for an answer the engine could not use, empty when it tried none. |
| `feature_rejection_reasons` | Why proposals of a lock or secret were refused, as fixed phrases such as `the lock was tried this turn`. |
| `obstacle` | How a check's difficulty was set against what was tried before: `as asked`, `kept` (the engine put back the earlier one) or `changed`. Empty with no check, or when the model did not name it. |
| `opening_drawn` | `true` when the engine drew how the story opens (narration variety). Only ever on an opening. |
| `opening_idea_ms` | How long the call for openings took, in milliseconds. |
| `opening_idea_failed` | `true` when that call failed or could not be read, so the opening went without one. |
| `overused_wordings` | How many overused phrases, first words, gestures and endings the turn was told to leave out. A count: never the words. |
| `stock_names_said` | How many of the names a model must not invent (#1442) the narration gave someone or something new. A count: never the names. |
| `duration_ms` | Time from the start of the turn until it ended. |
| `error_type` | Only for `client_unexpected`: the exception type, never its message. |
| `opening` | Present only on a campaign's opening turn: `card` (a card's greeting as written: offline mode, and direct mode before #477), `rewritten` (a card's greeting rewritten by the model, direct mode, #477), `generated` (written by the model with no greeting, direct mode) or `template` (offline mode). Kept on replay. |
| `cut_off` | Present only, as `true`, when the provider cut the reply off at the output token limit after narration arrived: the turn kept the narration and skipped its state updates (#481). Also set when a reply was still cut short at a quote mark after two more tries (`cut_at_quote` or `blank_run`, #1162). |
| `requests` | Every model request of the turn that reported its usage, in order, as `purpose@host` (#1162): `check`, `opening`, `story`, `updates` (the follow-up for a reply with no JSON object, #694) or `other`, and the OpenRouter host that served it, such as `story@DeepInfra`. `-` when no host was named, `other` when the name was not a short plain one. |
| `request_failures` | Present when a request of the turn failed: each one's purpose and error code, in order, such as `story:provider_timeout` (#1162). `story:cut_at_quote` is a story asked for again because it stopped at an unescaped quote mark; `story:blank_run` one asked for again because only blanks came after the narration. |
| `object_missing` | Present only, as `true`, when the story reply came whole but with no JSON object, only prose, so it carried no state updates (#694). |
| `updates_recovered` | With `object_missing`: `true` when one follow-up request recovered the updates (saved with the narration as shown), `false` when it failed or could not be read and the player was told the updates were skipped. |
| `limit` | Present only when a provider said a free limit was reached during the turn (#448): `rate` (too many requests) or `quota` (a quota used up). |
| `limit_provider` | With `limit`: the ID of the provider that reported it. |
| `retry_after_s` | With `limit`: the wait the provider asked for with `Retry-After`, in seconds, or empty. |
| `transient_retries` | How many times a request of the turn was sent again after a failure that may clear (a 5xx, a 408 or timeout, `provider_network` or `provider_disconnected`) before any narration was shown (#530): 0 or 1, once a turn for the check and story requests together. Always 0 in offline mode. |
| `backup` | Present when the campaign's backup was asked for: after `limit`, or after a failure that may clear failed again when sent again (#530). What became of it: `none` (none named), `same_as_turns` (the same provider and model, not tried), `not_ready` (no key, not on this device or not set up; not tried), `narration_started` (text had already arrived, so not tried), `used` (the turn switched to it once) or `limited` (switched, and the backup reported a limit too). |
| `backup_reason` | With `backup`: why it was asked for. `limit` (a free limit, #448) or `transient` (a failure that may clear, sent again once and failed again, #530). |
| `backup_provider` | With `backup`: the backup's provider ID, when one is named. |
| `refused_provider`, `refused_model` | Present when the story model declined an Explicit-mode turn and the campaign's refusal fallback was asked for (#699); `backup_reason` is then `refused` and `backup` says what became of the fallback (`used`, `none`, `not_ready`, `same_as_turns`). |
| `context_length` | Present when the device knows the story model's context (#531): the most tokens it reads and writes in one request, from OpenRouter's kept model list, a paid provider's suggested model or the catalog. Absent for an unknown context, when the prompt is sent as built. |
| `prompt_tokens_estimate` | With `context_length`: the story prompt's estimated tokens, with a 15% margin (about four ASCII characters a token, one for any other character). |
| `output_tokens_lowered` | Present when the story request's output limit was lowered so the prompt fits `context_length` (#531): the limit sent, never below 1,024 (or the campaign's own, when lower). |
| `examples_dropped` | Present, and `true`, when the story prompt was built again without the primary NPC's example lines so it fits `context_length` (#1031). |
| `history_budget_shrunk` | Present when the story prompt was built again with less history so it fits `context_length` (#531): the history budget used, `0` for none (the usual budget is 3,000). |

The place and reply fields hold counts and fixed words only: a place's name may come from the model, so it is never logged, and neither is the narration.

### Why did a turn add no places?

Read the turn's `turn_stream` fields in this order (#407):

1. `reply_format: plain` means the model did not reply in JSON, so the turn had no proposals.
2. `location_proposals_read: 0` with `proposals_read` above 0 means it proposed other things. `unknown_proposal_types` shows any types the engine does not know.
3. `location_proposals_rejected` above 0 means the proposals were refused, and `location_rejection_reasons` says why. `location_drop_reasons` says which parts of applied ones were left out.

A `reply_problem` means the reply could not be read at all, and the turn failed.

### Repair words

The engine reads replies from less exact models where it can do so without guessing (#407), and records what it fixed.

`reply_repairs`:

| Word | Meaning |
|---|---|
| `text_before_removed` | Text before the JSON object was hidden from the player. |
| `text_after_removed` | Text after the JSON object was ignored. |
| `proposals_key_case` | The proposals were under a key such as `Proposals`. |
| `proposals_wrapped` | A single proposal object was read as a list of one. |
| `proposals_null` | A `null` proposals value was read as none. |
| `proposal_type_normalized` | A location or move type was spelled another way, such as `Location`, `place` or `MOVE`. |
| `proposal_fields_moved` | A location or move proposal had its fields beside `type`, or a move gave its place as the whole `updates`. |
| `reason_dropped` | A location or move `reason` that was not text was left out, or a long one was cut. |
| `late_object_read` | A turn-reply object, or a bare list of proposals (#694), on a line after longer story text was read for its proposals and hidden from the player; the text is the narration (#653). |
| `late_json_removed` | JSON on a line after the story text that looked like a turn reply but could not be read, such as one cut off, was hidden from the player. Nothing in it was applied (#653). |
| `run_on_proposals_removed` | State updates that ran on from the story on the same line, usually inside the narration's own text, were hidden from the player (#1174). They were used only when whole, and when the reply had no others. |

`location_repairs`:

| Word | Meaning |
|---|---|
| `key_fixed` | A field name was spelled another way, such as `buildingType`, or a link had fields a link does not. |
| `reason_in_updates_ignored` | A `reason`, `type` or `id` inside `updates` was ignored. |
| `blank_value_ignored` | A blank, `null` or placeholder value such as `none` was ignored. |
| `value_case_fixed` | A value was spelled another way, such as `Settlement`, `heard of` or `NE`. |
| `kind_from_building_type` | A building type with no kind made the place a building. |
| `aliases_wrapped` | A single alias was read as a list of one. |
| `links_wrapped` | A single link was read as a list of one. |

`move_repairs`:

| Word | Meaning |
|---|---|
| `move_name_key_fixed` | The place was under `place`, `location`, `destination` or `to`. |
| `move_fields_ignored` | Fields a move does not have were ignored. |

## `campaign_model_changed`

One each time the player changes a campaign's model settings from the play screen (**Play settings** > **Model**, #334). A Save that changes nothing logs nothing. The change applies from the campaign's next turn, whose `turn_stream` event names the new `model`.

| Field | Meaning |
|---|---|
| `model` | The model the campaign now uses, with the default filled in when the field is blank. |
| `previous_model` | The model it used before, the same way. |
| `provider` / `previous_provider` | The provider IDs it now uses and used before (#446). |
| `backup_provider` | The backup provider ID for story turns, or empty when none (#448). |
| `temperature` | The temperature it now uses, with the default filled in. |
| `max_output_tokens` | The maximum output tokens it now uses, with the default filled in. |
| `reasoning` | Whether the campaign lets a reasoning model reason as it likes on story turns (#481) and story summaries (#499). `false` by default: OpenRouter is asked for `reasoning: {"effort": "minimal"}`, or `{"enabled": false}` for a Claude model whose thinking can be turned off (#694). |

It has no request ID and no campaign ID.

## `story_map_proposed`

One each time the player asks to **Build map from the story so far** (#355), when the request ends. It carries counts only, never a place's name or journal text.

| Field | Meaning |
|---|---|
| `outcome` | `ok`, or `error` when no places could be shown. |
| `category` | On an error: one of the categories below, such as `provider_auth` or `story_map_invalid_reply`. |
| `http_status` | OpenRouter's status, when one arrived. |
| `model` | The model asked, from the campaign's model settings. |
| `turns_read` | The turns sent in the request. |
| `turns_left_out` | The oldest turns left out to fit the request. |
| `places_proposed` | The places the reply proposed that could be read. |
| `items_skipped` | The reply's items that were skipped: no name, a repeated name, or past the limit of 40. |
| `hidden_matches` | Proposed places that match a place hidden from the player, which are not shown. |
| `proposals_rejected` | Proposed places the engine refused. |
| `items_shown` | The places shown for review. |
| `duration_ms` | Time from the start of the request until it ended. |

## `story_map_kept`

One when the player keeps places from the review. It carries counts only.

| Field | Meaning |
|---|---|
| `places_kept` | The places the player kept. |
| `places_created` | The new places saved. |
| `places_updated` | The places already on the map that changed. |
| `parts_dropped` | Other names, parents and routes left out. |
| `location_contradictions` | Routes left out because they point another way than the map's. |
| `turns_linked` | Turns with no place that were linked to one. |
| `turns_unclear` | Turns two unrelated places claimed, left with no place. |

Neither event is kept on the Turn events screen.

## `story_summary`

One for each story summary request (#475), however it ended. In direct mode, after a turn is saved and a summary is due, the provider sends one request apart from the turn; no event is logged when none is due. The event holds no text: neither the summary nor the turns.

| Field | Meaning |
|---|---|
| `request_id` | The request's own ID, not the turn's |
| `operation` | `story_summary` |
| `model`, `provider` | The campaign's story model and its provider ID (never the backup) |
| `outcome` | `saved`; `failed` (the request or the save failed); `unreadable` (the reply held no summary, such as a reply in the turn's JSON format); `stale` (the turns changed while it ran, by a restore or a delete, so nothing was saved) |
| `category` | For `failed`: the provider error's code (as in `turn_stream`), `story_summary_timeout` (over the 2-minute limit), or `client_unexpected` |
| `http_status` | The provider's HTTP status, when there was one |
| `turns_summarized`, `through_sequence` | How many turns the request covered anew, and the stored sequence of the last |
| `failures` | Failed attempts in a row after this one (#500): `0` for `saved`, the count so far for `stale`, and one more for `failed` or `unreadable` |
| `duration_ms` | How long the request took |

The level is `info` for `saved`, `warning` otherwise. A summary that was not saved is still due, and is sent again after 1, 2, 4, then at most 8 turns while it keeps failing (#500); a turn that waits logs no event. Events with a rising `failures` mean the model or provider keeps failing it. The player is never shown the failure.

## `outline_generated`

One each time a campaign outline is generated, in either mode, when the request ends (#408). It carries identifiers and counts only, never the brief, reply text, titles, place names or the campaign ID. It is kept on the Turn events screen.

| Field | Meaning |
|---|---|
| `outcome` | `ok`, or `error` when no outline was saved. |
| `category` | On an error: `outline_invalid_reply`; a `provider_*` category such as `provider_truncated` or `provider_auth`; `outline_request_invalid`; `direct_not_configured`; `campaign_not_found`; `campaign_invalid`; or `client_unexpected`. |
| `http_status` | OpenRouter's status, when one arrived. |
| `problem` | For `outline_invalid_reply`: the check the act's reply failed. It names fields and counts, such as `a scene has 1 beats, not the 3 asked for`, and never quotes the reply. |
| `provider_mode` | `direct` or `offline`. |
| `model` | Direct mode: the model asked, from the campaign's model settings. |
| `act_count`, `scenes_per_act`, `beats_per_scene` | The size asked for, once the parameters were accepted. |
| `acts_written` | Direct mode: the acts whose reply was read before the request ended. Each act is its own request (#412), so on an error the act that failed is `acts_written` + 1. Null offline. |
| `repairs` | The repairs made to a model's replies (all acts), comma-separated, or null when there were none (see below). |
| `places_named` | The scenes whose reply named a place. |
| `cast_cards` | Direct mode: the character cards sent in the prompt (#411). Null offline. |
| `duration_ms` | Time from the start of the request until it ended. |

A less exact model's reply is read where that is safe, and each repair is recorded by a fixed identifier:

| Repair | Meaning |
|---|---|
| `surrounding_text_removed` | Prose before or after the JSON object, or after a code fence, was ignored. |
| `wrapper_removed` | The outline was the only entry of a wrapper object. |
| `extra_items_trimmed` | Acts, scenes or beats beyond those asked for were dropped. |
| `non_object_items_dropped` | Acts, scenes or beats that were not objects were dropped. |
| `text_coerced` | A number or boolean was read as text. |
| `title_shortened` | A title or outcome label over 200 characters was cut. |
| `objective_from_title` | A missing or empty beat objective became the beat's title. |
| `placeholder_notes_cleared` | Director notes such as "None" or "n/a" were taken as no notes. |
| `placeholder_text_cleared` | Optional text that only copied the reply template, such as `<director-only guidance>`, was taken as empty. |
| `outcomes_repaired` | `possible_outcomes` was not a list of objects: text items became labels, one object became a list, anything else was dropped. |

## `snapshot_rows_skipped`

A `warning`, one per table, when a restore finds rows of another campaign in the snapshot it restores and skips them (#556). An import refuses such a snapshot, so this means a damaged database. It is not kept on the Turn events screen.

| Field | Meaning |
|---|---|
| `table` | The engine table the rows were for, such as `campaign_facts`. |
| `count` | How many rows of that table were skipped. |

It never carries the rows, their IDs or either campaign's ID.

## Categories

These names are stable: tests and reports may depend on them.

**OpenRouter (direct mode)**

| Category | Meaning | Usual cause |
|---|---|---|
| `provider_key_missing` | No key is saved for the campaign's provider. Nothing was sent. | The player has not saved that provider's key on the **Providers** page. |
| `provider_auth` | OpenRouter returned 401 or 403. | Missing, wrong or revoked key. |
| `provider_payment_required` | 402, or Anthropic's 400 whose body says the credit balance is too low (#508). | No credit left on the key's account. |
| `provider_rate_limited` | 429, or a 403 or in-stream error that names a rate limit (#448). | Too many requests for the key or model: a free per-minute limit. |
| `provider_quota_exhausted` | 429 whose body names a quota or a daily limit, or a 402/403 that names a quota (#448). | A free daily, monthly or credit quota is used up. |
| `provider_unavailable` | 5xx, or Anthropic's `overloaded_error`. Sent again once before any narration, then the backup is tried (#530). | OpenRouter or the model's host is down. |
| `provider_rejected` | Another 4xx. | Unknown model, or a request OpenRouter refused. |
| `provider_context_exceeded` | The prompt and output limit do not fit the model's context (#531): a 400 or 413 whose body says so (`context_length_exceeded`, "maximum context length", "prompt is too long" and the like; the body is never shown or logged), or, when the device knows the context, a turn that could not fit even with the lowest output limit and no history, so nothing was sent. Not a limit: no backup is used. | Large character cards, or a large output limit, for a model with a small context. Choose a model with a larger context, or shorten the cards. |
| `provider_timeout` | No response in time, or 408. Sent again once before any narration (#530). | Slow model or network. |
| `provider_network` | The connection failed. Sent again once before any narration (#530). | DNS, TLS or connectivity. |
| `provider_disconnected` | The connection dropped after text had been shown, or the reply stream ended without its end marker (`[DONE]` or a `finish_reason`; Anthropic's `message_stop`, #523). | Network drop mid-reply. |
| `provider_malformed_stream` | The stream was not valid server-sent events JSON. | Proxy or upstream fault. |
| `provider_malformed_response` | A non-streaming reply was not JSON. | Proxy or upstream fault. |
| `provider_empty_stream` | The stream ended with no text. | Upstream fault. |
| `provider_truncated` | The reply hit the output token limit before any narration. A story turn cut off after narration arrived keeps it instead (`cut_off`, #481). | Increase the campaign's max output tokens, or turn off the campaign's reasoning switch. |
| `provider_stream_error` | OpenRouter reported an error inside the stream. | Upstream fault mid-reply. |
| `provider_refused` | A paid provider's model declined to write the reply (#508): Anthropic's `stop_reason: refusal`, or OpenAI's or xAI's `finish_reason: content_filter` or `refusal` delta. Not a limit: no backup is used. | The action or story touched the model's safety rules; reword it or choose another model. |
| `provider_error` | Any other OpenRouter failure. | Check `http_status`. |

**The engine on the device**

| Category | Meaning |
|---|---|
| `context_character_missing` | The campaign's player character or primary NPC could not be loaded. Nothing was sent. |
| `context_sx5_unavailable` | The SX-5 framework could not be downloaded, or did not match its pinned hash. Nothing was sent. |
| `model_invalid_output` | The reply looked like JSON but was not a valid turn. The model ignored the output contract. |
| `turn_failed` | A turn error without a more specific category. A bug: every failure should name one. |
| `campaign_not_found` | The campaign is not in the local database. |
| `campaign_invalid` | The stored campaign, a character or its engine state is not in a form the engine can read. Nothing was sent. |
| `turn_invalid` | The engine refused the turn itself, such as an empty action. Nothing was saved. |
| `outline_invalid_reply` | Direct mode: the model's reply was not a usable outline (no JSON object, fewer acts, scenes or beats than asked for, a missing title, or director notes in a player summary). `outline_generated` names the check in `problem`. Nothing was saved; asking again, or another model, can succeed. |
| `outline_request_invalid` | The outline parameters were refused, such as an empty brief. Nothing was sent. |
| `outline_edit_refused` | A beat could not be split, replaced or moved as asked, such as a beat that is finished. Nothing was saved. |
| `story_map_invalid_reply` | Direct mode: the model's reply to **Build map from the story so far** was not a list of places. Nothing was saved; asking again can succeed. |
| `story_map_no_turns` | The campaign has no turns, so there is no story to read. Nothing was sent. |
| `story_map_no_places` | The model's reply held no place that could be shown. Nothing was saved. |

**The app**

| Category | Meaning |
|---|---|
| `stream_idle_timeout` | Nothing arrived for longer than the idle timeout. |
| `turn_aborted` | With `outcome` `cancelled`: the player pressed Stop, or left, while a direct turn's request was running, and the request was closed (#526). Not an error. |
| `direct_not_configured` | Direct mode has no OpenRouter client. |
| `storage_unavailable` | There is no local database. |
| `client_unexpected` | Anything else: a bug. `error_type` names the exception. |

## What is never logged

- OpenRouter keys, `Authorization` headers and any other credentials.
- Prompts, player input and generated text.
- Campaign, character and outline content, and campaign IDs.
- Exception messages and stack traces, which can quote any of the above. Only the exception type is logged, as `error_type`.

Events are built only from fixed field names, numbers and the categories above. As a second safeguard, every message and string field passes through `DiagnosticLogger.redact`, which replaces:

- `Authorization`, `Bearer`, `X-OpenRouter-Key`, `api_key`, `access_token`, `refresh_token`, `secret` and `password` values;
- `sk-…` keys;
- any run of 32 or more letters and digits.

String fields are cut to 300 characters. `client/test/client_diagnostics_test.dart` checks that no key, player input, narration or campaign ID reaches the output.

When adding a log line, log a fixed event name and numbers or categories. Never pass text that came from the player, the model or a card. Model IDs, such as `openai/gpt-4o-mini`, are identifiers from OpenRouter's list and may be logged; text a model wrote never is.

## Crash reports

The app keeps a report of each uncaught error on the device (`client/lib/services/crash/crash_reports.dart`). From startup, once local storage is open, `CrashReporter` handles Flutter's errors (after showing them as Flutter does) and the platform's uncaught errors (and keeps the app running), and logs a `crash` event at `error` level with `kind` and `error_type`.

- A report holds only the time, where the error was caught (`flutter` or `platform`, with the Flutter library that reported it), the error's type, and its first 20 stack frames. It never holds the error's message, which may quote a prompt, a card or narration. Frames have file paths cut to the file name, so no account name is kept, pass through `redact`, and are cut to 300 characters.
- The latest 20 reports are kept in the app's local cache (the local database). A report that cannot be read is skipped.
- Nothing is sent anywhere, so recording needs no opt-in. The **Crash reports** screen, from **Tools** on the home screen with Advanced features on, lists them; the player can read and copy a report to share it, or clear them all.
- Errors before local storage opens, such as a database that cannot be opened, are not recorded; the startup error screen covers that case.

## Turn events on the device

A release build has no service to receive `dart:developer`'s log, so the app also keeps the latest `turn_stream`, `campaign_model_changed`, `outline_generated` and `story_summary` events on the device (#310, #334, #408, #475, `client/lib/services/crash/turn_events.dart`).

- Each is the record the logger writes, already redacted, with the time it was kept added. No other event or message is kept.
- The latest 100 are kept in the app's local cache (the local database), newest first. One that cannot be read is skipped.
- Nothing is sent anywhere. The **Turn events** screen, from a campaign's play screen with Advanced features on (**More** > **Behind the scenes** > **Turn events**), lists turns by outcome and category, model changes as "Model changed" with the new model, and outline generations as "Outline · " with the outcome and any category, such as "Outline · error · outline_invalid_reply"; the player can open one, copy them all (a heading, then one JSON line per event) to share with a problem report, or clear them.

## Usage log on the device

The usage log (#967, [ADR-024](../decisions/ADR-024-local-usage-log.md)) records which screens and controls the player uses, so the most common path can be found and simplified. It is **on by default**. Every launch the home screen says so, with a **Turn off** button in the notice; Settings has the switch, **Show most common paths** and **Delete the log**.

- **What a line holds:** the time, a random number for the launch, the kind (`open`, `back` or `tap`), the screen's type name, and for a tap the control's type, its string key, its icon and the nearest surrounding key. One central hook records it (`UsageRecorder`): a navigator observer and one pointer listener. No screen calls it.
- **What it never holds:** anything typed or read, a control's text, a name, a key, a server address or a file path. A text field is recorded as a `TextField` tap, never its content.
- **Where:** `usage_log.jsonl` in the app-support folder. It is not in the database, so it is in no backup and no export, and nothing sends it anywhere.
- **Limits:** 1 MiB, then the oldest half goes; events older than 90 days go when it trims.
- **Reading it:** Settings › Usage log › Show most common paths lists the screens opened most, the controls used most and the three-step runs that repeat most. It copies the summary, or the whole log as CSV.

## Reports of AI replies

The player can report something a model wrote to the developer from inside the app (#656, [ADR-027](../decisions/ADR-027-reports-of-ai-replies.md)). It is the only thing the app sends to the developer, and only when the player presses **Send report**. The latest 50 are kept on the device under **Tools › Reports**. How the developer reads them: [tools/report_worker](../../tools/report_worker/README.md).

## Retention

Apart from the reports above, the app sends the developer nothing. The platform log keeps lines as long as the platform does. Crash reports are kept on the device until the player clears them or more than 20 build up, and turn events until the player clears them or more than 100 build up. The usage log is kept until the player deletes it or it passes its limits (see above).

## Reviewing reports

There is no telemetry (the usage log stays on the device), so review the reports of AI replies and what players and testers share: a request ID with copied turn events or a log excerpt, or a copied crash report. For each release, and when reports come in:

1. **Error mix.** Group the reported `category` values:
   - `provider_auth` or `provider_payment_required` mean keys or credit, usually a player-side fix.
   - `provider_unavailable`, `provider_timeout` and `provider_network` point to OpenRouter or the network. Check OpenRouter's status before changing anything.
   - `model_invalid_output`: the turn's `model` field names the model. Some models follow the output contract poorly. (Before #519, a proposal that failed validation failed the turn as `model_invalid_update`; it is now left out and counted in `npc_proposals_rejected` or `proposal_envelopes_rejected`.)
   - Any `client_unexpected`, `turn_failed` or crash report: a bug. Open an issue with the `request_id` or report, and `error_type`.
2. **Rejected proposals.** High `*_rejected` counts for one model mean it handles the turn contract poorly.
3. **Cancelled turns.** Many `cancelled` outcomes mean players are leaving mid-reply, which often follows slow responses.
4. **Redaction spot check.** Search a shared log for `sk-`, `Bearer ` followed by anything other than `[REDACTED]`, and a known test campaign's title. Any hit is a security bug.
