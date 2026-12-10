# Observability

The backend writes one JSON object per log line to standard error. The Flutter client writes lines of the same shape to the platform log; see [Client diagnostics](#client-diagnostics). This page lists the events you can rely on, what each field means, what is never logged, and what to review.

Set the level with `AZERPG_LOG_LEVEL` (default `INFO`). Provider and turn failures are logged at `warning`, successes at `info`.

## Correlation

Every request gets a request ID. The ID comes from the caller's `X-Request-ID` header if it is 1–64 letters, digits, `.`, `_` or `-`; otherwise the server makes a new UUID. The ID is:

- returned in the `X-Request-ID` response header, so the client can show or report it;
- added as `request_id` to every line logged while that request runs, including the provider and turn events below.

To follow one player's failed turn, search for its `request_id`.

## Events

Each event has `level`, `logger`, `message` (the same as `event`), `event` and `request_id`, plus the fields below.

### `request_completed` (logger `azerpg.request`)

One per HTTP request.

| Field | Meaning |
|---|---|
| `method` | HTTP method. |
| `route` | The route template, such as `/api/v1/campaigns/{campaign_id}/turns/stream`. Never the actual URL, which holds IDs. |
| `status` | Response status code. For a streamed turn this is `200` even if the turn later fails; see `turn_generation`. |
| `duration_ms` | Time until the response started. For streams, the time to the first byte. |

An exception that escapes a handler is logged as `request_failed` with the same fields, `status` 500 and `error_type`.

### `provider_request` (logger `azerpg.provider`)

One per call to OpenRouter, logged when the call ends for any reason.

| Field | Meaning |
|---|---|
| `operation` | `chat_stream`. |
| `provider` | `openrouter`. |
| `provider_mode` | `backend` (the player's key came with the request) or `direct` (the server's own key). |
| `model` | The model ID requested. |
| `outcome` | `ok`, `error`, or `cancelled` (the client went away before the reply finished). |
| `error_code` | See [Error codes](#error-codes). Empty when `outcome` is `ok`. |
| `http_status` | Upstream HTTP status of the last attempt, or empty if no response arrived. |
| `retry_count` | Attempts after the first. Retries happen only before any text reaches the player. |
| `chunks` | Number of text chunks received. |
| `duration_ms` | Total time including retries. |

### `turn_generation` (logger `azerpg.turns`)

One per turn, logged when the turn ends.

| Field | Meaning |
|---|---|
| `operation` | `turn`. |
| `provider` | Provider class, such as `OpenRouterLLMProvider` or `MockLLMProvider`. |
| `outcome` | `ok`, `error` or `cancelled`. |
| `error_code` | See below. Empty when `outcome` is `ok`. |
| `duration_ms` | Time from the start of generation until the turn was saved or failed. |

The same `error_code` is sent to the client in the stream's `error` event, as `{"error": "<message>", "code": "<error_code>"}`.

## Error codes

These codes are stable: dashboards and the client may depend on them.

| Code | Meaning | Usual cause |
|---|---|---|
| `provider_auth` | OpenRouter returned 401 or 403. | Missing, wrong or revoked key. |
| `provider_payment_required` | 402. | No credit left on the key's account. |
| `provider_rate_limited` | 429 after retries. | Too many requests for the key or model. |
| `provider_unavailable` | 5xx after retries. | OpenRouter or the model's host is down. |
| `provider_rejected` | Another 4xx. | Unknown model, or a request OpenRouter refused. |
| `provider_timeout` | No response in time after retries, or 408. | Slow model or network. |
| `provider_network` | Connection failed after retries. | DNS, TLS or connectivity. |
| `provider_disconnected` | The connection dropped after text had been shown. | Network drop mid-reply. Not retried, so text isn't repeated. |
| `provider_malformed_stream` | The stream was not valid server-sent events JSON. | Proxy or upstream fault. |
| `provider_empty_stream` | The stream ended with no text. | Upstream fault. |
| `provider_truncated` | The reply hit the output token limit. | Increase the campaign's max output tokens. |
| `provider_stream_error` | OpenRouter reported an error inside the stream. | Upstream fault mid-reply. |
| `provider_unexpected` | An unclassified error inside the OpenRouter provider. | A bug; check `error_type`. |
| `provider_failed` | A non-OpenRouter provider raised an unclassified error. | A bug, or a test provider. |
| `context_character_missing` | The campaign's player character or primary NPC could not be loaded. The provider was not called. | The character was deleted, or its role changed. The prompt preview answers 409. |
| `context_sx5_unavailable` | The SX-5 framework could not be loaded while building the prompt. The provider was not called. | Framework source unreachable or its checksum changed. The prompt preview answers 503. In direct mode the client reports the same code when its own download fails or does not match the pinned hash; nothing is sent to OpenRouter. |
| `model_empty_reply` | The provider returned no text at all. | Upstream fault. |
| `model_invalid_output` | The reply looked like JSON but was not a valid turn. | The model ignored the output contract. |
| `model_invalid_update` | A proposed state update failed validation. | The model proposed an invalid NPC change. |
| `turn_id_conflict` | A turn ID was reused for a different action. | Client bug. |
| `turn_in_progress` | Another request saved a turn with the same ID first. | A retry raced the original request. |
| `turn_unexpected` | Any other failure while finishing a turn. | A bug; check `error_type`. |
| `turn_failed` | A turn error raised without a more specific code. | A bug: every raise site should set a code. |

## What is never logged

- OpenRouter keys, `Authorization` headers and any other credentials.
- Prompts, player input and generated text.
- Campaign, character and outline content, and campaign and turn IDs in URLs.
- Exception messages and tracebacks, which can quote any of the above. Only the exception type is logged, as `error_type`.

The provider and turn events are built only from fixed field names, numbers and the codes above. As a second safeguard, every message and string field passes through `redact` in `backend/app/observability.py`, which replaces:

- `Authorization`, `Bearer`, `X-OpenRouter-Key`, `api_key`, `access_token`, `refresh_token`, `secret` and `password` values;
- `sk-…` keys;
- any run of 32 or more letters and digits.

String fields are cut to 300 characters. `backend/tests/test_provider_observability.py` checks that none of these values reach the output.

When adding a log line, log a fixed event name and numbers or codes. Never pass text that came from the player, the model or a request.

## Client diagnostics

The Flutter client logs through `DiagnosticLogger` (`client/lib/services/diagnostic_logger.dart`). Each line is a JSON object with `level`, `logger` (`azerpg.client`) and either `message` or `event`, written to the platform log through `dart:developer` (`flutter logs`, or the IDE's debug console).

### `turn_stream`

One per turn, in every provider mode, logged when the turn ends.

| Field | Meaning |
|---|---|
| `request_id` | In backend mode, the ID sent as `X-Request-ID`, or the one the server sent back if it replaced it. Search the backend logs for the same value. In direct and offline modes, an ID made by the client for this turn. |
| `operation` | `turn`. |
| `provider_mode` | `backend`, `direct` or `offline`. |
| `outcome` | `ok`, `error`, `timeout` (the stream went quiet for longer than the idle timeout) or `cancelled` (the page stopped listening: the player pressed Cancel, left, or the page's own time limit ran out). |
| `category` | Empty when `outcome` is `ok`; see the table below. |
| `http_status` | The campaign server's status in backend mode, or OpenRouter's in direct mode, if one arrived. |
| `attempt` | 1 for the first try of a turn; 2 or more when the player retried the same turn in this session. |
| `retry` | `true` when `attempt` is above 1. |
| `replayed` | `true` in direct mode when a retry found the turn already saved and replayed it without a request. |
| `chunks` | Text chunks the player was shown. |
| `beat_advanced` | `true` when the turn finished the campaign's active beat. Always `false` in backend and offline mode. |
| `beat_proposals_rejected` | How many of the model's beat proposals the engine refused. The turn is saved all the same. |
| `facts_recorded` | How many memory, relationship and world fact proposals the engine applied. Always 0 in backend and offline mode. |
| `fact_proposals_rejected` | How many of the model's fact proposals the engine refused. The turn is saved all the same. |
| `continuity_warnings` | How many continuity warnings the turn was saved with, the engine's and the model's. Always 0 in backend and offline mode. |
| `continuity_warnings_rejected` | How many of the model's continuity warnings the engine refused. |
| `check_rolled` | `true` when a narrative check was rolled for the turn. Always `false` in backend and offline mode. |
| `check_decision_unreadable` | `true` when the model's answer on whether a check is needed could not be read. The turn is then played without a check. |
| `mechanical_applied` | How many hit point and condition changes the engine applied. Always 0 in backend and offline mode. |
| `mechanical_rejected` | How many hit point and condition proposals the engine refused. The turn is saved all the same. |
| `duration_ms` | Time from the start of the turn until it ended. |
| `error_type` | Only for `client_unexpected`: the exception type, never its message. |

When a turn fails, the player sees a fixed, safe message followed by `(Request <request_id>)`. Ask players to quote that ID; it finds both the client line and, in backend mode, every backend line for the turn.

### Client categories

In backend mode, a failure the backend reported in the stream keeps the backend's [error code](#error-codes), such as `provider_rate_limited`. In direct mode, OpenRouter failures use the same `provider_*` codes as the backend, and the device engine uses the backend's `context_character_missing`, `context_sx5_unavailable`, `model_invalid_output` and `model_invalid_update`. The client adds these:

| Category | Meaning |
|---|---|
| `server_unreachable` | The campaign server could not be reached. |
| `server_timeout` | The campaign server did not start the stream, or answer a request, in time. |
| `server_key_required` | 401: the server needs the player's OpenRouter key. |
| `campaign_not_found` | 404: the server doesn't know the campaign. In offline or direct mode, the campaign is not in the local database. |
| `campaign_invalid` | Offline or direct mode: the stored campaign, a character or its engine state is not in a form the engine can read. Nothing was sent. |
| `turn_invalid` | Offline or direct mode: the engine refused the turn itself, such as an empty action. Nothing was saved. |
| `outline_invalid_reply` | Direct mode: the model's reply was not a usable outline (not in the format, the wrong number of acts, scenes or beats, or director notes in a player summary). Nothing was saved; asking again can succeed. |
| `outline_request_invalid` | Offline or direct mode: the outline parameters were refused, such as an empty brief. Nothing was sent. |
| `outline_edit_refused` | Offline or direct mode: a beat could not be split, replaced or moved as asked, such as a beat that is finished. Nothing was saved. |
| `turn_conflict` | 409: the action conflicts with a saved turn. |
| `server_unavailable` | 503: for example, the SX-5 framework or the provider is not configured. |
| `server_error` | Any other HTTP error from the campaign server. |
| `server_reported_error` | The stream reported an error without a usable code. |
| `stream_malformed` | The stream was not valid JSON events. |
| `response_malformed` | The turn list or recap was not the JSON the client expects. |
| `stream_disconnected` | The stream ended before the turn completed. |
| `stream_idle_timeout` | Nothing arrived for longer than the idle timeout. |
| `insecure_transport` | Backend mode refused to send the key over plain HTTP to a remote server. |
| `provider_key_missing` | Direct mode has no stored OpenRouter key. |
| `provider_empty_stream` | Direct mode: OpenRouter returned no text. |
| `provider_malformed_response` | Direct mode: a non-streaming OpenRouter reply was not JSON. |
| `direct_not_configured` | Direct mode has no OpenRouter client. |
| `storage_unavailable` | Offline or direct mode has no local database. |
| `client_unexpected` | Anything else: a bug. `error_type` names the exception. |

The same rules as the backend apply to what is never logged. The client uses the same `redact` patterns, logs only exception types, and limits strings to 300 characters. `client/test/client_diagnostics_test.dart` checks that no key, player input, narration or campaign ID reaches the output.

### Crash reports

The client keeps a report of each uncaught error on the device (`client/lib/services/crash/crash_reports.dart`). From startup, once local storage is open, `CrashReporter` handles Flutter's errors (after showing them as Flutter does) and the platform's uncaught errors (and keeps the app running), and logs a `crash` event at `error` level with `kind` and `error_type`.

- A report holds only the time, where the error was caught (`flutter` or `platform`, with the Flutter library that reported it), the error's type, and its first 20 stack frames. It never holds the error's message, which may quote a prompt, a card or narration. Frames have file paths cut to the file name, so no account name is kept, pass through `redact`, and are cut to 300 characters.
- The latest 20 reports are kept in the app's local cache (the local database, or secure storage on the web build). A report that cannot be read is skipped.
- Nothing is sent anywhere, so recording needs no opt-in. The **Crash reports** screen, from the home screen, lists them; the player can read and copy a report to share it, or clear them all.
- Errors before local storage opens, such as a database that cannot be opened, are not recorded; the startup error screen covers that case.

## Retention

The backend does not store logs itself; whatever collects standard error decides retention. Recommended:

- Keep `info` and `warning` events for 30 days. That covers a release cycle and pilot feedback.
- Keep aggregate counts by `error_code` and `provider_mode` for as long as they are useful. They contain no player data.
- Do not ship backend logs to a third party without reviewing this page first.

## Operator review checklist

There are no hosted dashboards yet. Until there are, review the logs weekly and after every release:

1. **Failure rate.** Count `turn_generation` events by `outcome`. More than 5% `error` over a day needs a look.
2. **Error mix.** Group `error_code`:
   - A rise in `provider_auth` or `provider_payment_required` means keys or credit, usually a player-side fix.
   - `provider_unavailable`, `provider_timeout` and `provider_network` point to OpenRouter or the network. Check OpenRouter's status before changing anything.
   - `provider_rate_limited` above a few per day: consider fewer retries or a cheaper model.
   - `model_invalid_output` or `model_invalid_update`: check which `model` the matching `provider_request` events used. Some models follow the output contract poorly.
   - Any `provider_unexpected`, `turn_unexpected` or `request_failed`: a bug. Open an issue with the `request_id` and `error_type`.
3. **Latency.** Look at `provider_request.duration_ms` by `model`. A sustained rise in the 95th percentile is worth raising.
4. **Retries.** If many successful `provider_request` events have `retry_count` above 0, upstream is flaky, even though players aren't seeing failures yet.
5. **Cancelled turns.** Many `cancelled` outcomes mean players are leaving mid-reply, which often follows slow responses.
6. **Redaction spot check.** Search a day of logs for `sk-`, `Bearer ` followed by anything other than `[REDACTED]`, and a known test campaign's title. Any hit is a security bug.
