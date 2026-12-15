# Issue #735: campaign fill sends card text past the limit, and handles reasoning models

Source: the campaign fill playtests (#721), `thoughts/shared/playtests/2026-12-14-campaign-fill-*.md`.

## Scope

In scope:

- Fill requests (`CampaignFillGenerator`: Fill in the rest, Expand, Regenerate) send each card's
  description past the 1,500-character cut and its lorebook entries as `extra_context`, within a
  size limit.
- A card whose text was not all sent is marked in the prompt; the system prompt names the extra
  context and the mark.
- Fill requests ask for a larger output limit, and an empty reply cut off at the limit becomes a
  clear, retryable fill message.
- Alternate greetings are not sent.
- The playtest tool sends the new prompt as the app does, and the playtest is repeated.

Out of scope: the relationship suggester (#667) keeps its message unchanged; story turns and other
`generate` callers keep their output limit; light reasoning for fill (fill uses the non-streaming
`generate`, which has no light-reasoning path).

## Steps

1. `InferenceClient.generate` and `AnthropicClient.generate` take an optional `maxOutputTokens`
   for one request, as `streamGenerate` already does. When the reply has no text and the provider
   says it stopped at the limit (`finish_reason: length`, Anthropic `stop_reason: max_tokens`),
   they throw `InferenceClient.truncated` instead of the generic "returned no generated content".
   Test fakes that override `generate` take the new parameter.
2. New `lib/services/campaigns/campaign_fill_cards.dart`: `campaignFillCards(cards)` builds the
   `cards` list of the fill prompt. Each card keeps `role` and `details`
   (`relationshipSuggestMessage`, unchanged). It adds `extra_context` with `description_rest`
   (the flattened description past the cut, macros filled) and `lorebook` (enabled entries with
   content, `name: content`, each entry cut at 1,000 characters). Limits: 6,000 characters per
   card, 12,000 for all cards, taken in card order, description first. `card_text_cut: true`
   when any of the card's text was not sent in full: a personality, scenario or first message
   over the line limit, or extra context cut or dropped to fit.
3. `CampaignFillGenerator`: uses `campaignFillCards`; adds the system prompt sentence naming
   `extra_context` and `card_text_cut`; passes `maxOutputTokens: campaignFillMaxOutputTokens`
   (8,192); maps `InferenceClient.truncatedCode` to a new `CampaignFillFailureKind.cutOff` with a
   message that says the model used its output limit, the text is kept, and to try again or
   choose another model. `cutOff` is retryable.
4. Playtest tool: the S2 "with extra_context" variant now adds only the alternate greetings (the
   app sends the rest); the planted-detail matrix still reports what was sent and used. Run it on
   the paid model and the free reasoning model, and save the reports.

## Error handling

- No lorebook, an unreadable lorebook or a short description: no `extra_context`, nothing else
  changes.
- Empty reply at the limit: `cutOff` message, retry offered; text kept.
- Empty reply for another reason: unchanged (`task.explain`).

## Tests (by acceptance criterion)

| Criterion | Test |
|---|---|
| Lorebook and description tail sent within a limit | `campaign_fill_cards_test.dart`: tail and lorebook present; per-card and total limits; disabled and empty entries skipped; macros filled |
| Note when a card was cut | same file: `card_text_cut` set for a long personality, for a budget cut; absent for a short card |
| System prompt names the extra context | `campaign_fill_generator_test.dart`: system prompt mentions `extra_context`; request body carries the card's `extra_context` |
| Larger output limit | `campaign_fill_generator_test.dart`: request `max_tokens` (or the provider's field) is 8,192 |
| Clear message for an empty reasoning reply | generator test: `finish_reason: length` with empty content gives `cutOff`; `campaign_fill_failure_test.dart`: retryable; client tests for OpenRouter and Anthropic |
| No alternate greetings | cards test: a card with alternate greetings sends none of their text |
| Repeat the playtest | reports under `thoughts/shared/playtests/2026-12-15-campaign-fill-*` |

## Decisions made autonomously

- **Output limit value**: 8,192. The free reasoning model used 1,100–4,100 output tokens per fill;
  8,192 leaves room without asking every model for its maximum. Revisit if a small-context model
  rejects prompt + 8,192.
- **Fixed limit, not the campaign's setting**: fill also runs before a campaign exists, and the
  campaign's output limit is tuned for story turns. Revisit if players want to control it.
- **Size limits**: 6,000 characters per card, 12,000 total, 1,000 per lorebook entry. The playtest
  card added about 900 prompt tokens for roughly 3,300 characters; 12,000 characters is about
  3,000 tokens at most.
- **New failure kind `cutOff`** rather than reusing `unreadable`, so the message can say why.
- **`relationshipSuggestMessage` unchanged**; the fill adds its extra context beside it.
