# Release recovery smoke

Checks what a release does when OpenRouter fails, disconnects or recovers, and when the app is closed in the middle of a turn. A release desktop build in direct mode is pointed at a fake OpenRouter, and a tester follows the steps below.

Until #304 an automated run also played these scenarios against the Python backend. It was removed with the backend (ADR-010); the scenarios it covered on the device are covered by `client/test/credential_boundaries_test.dart`, `client/test/client_diagnostics_test.dart` and the turn recovery tests.

## What the player should see

The fake OpenRouter (`tools/fake_openrouter.py`) picks its behaviour from the API key: `sk-smoke-<scenario>-<anything>`. The error code is the `category` that `turn_stream` logs (see [observability.md](observability.md)). The messages were written for the backend; the app's wording can differ, but each must say what to do next.

| Scenario key | What happens | Error code | The player sees |
|---|---|---|---|
| `sk-smoke-auth-1` | 401, with a body that quotes the key and the prompt | `provider_auth` | "OpenRouter rejected the key. Check it on the Providers page." |
| `sk-smoke-payment-1` | 402 | `provider_payment_required` | "Your OpenRouter account is out of credit. Add credit and try again." |
| `sk-smoke-rate_limit-1` | 429 on every request | `provider_rate_limited` | "OpenRouter's free limit was reached: too many requests for now. Wait a minute, then try again." followed by OpenRouter's free limits from the catalog (#448). |
| `sk-smoke-unavailable-1` | 503 on every request | `provider_unavailable` | "OpenRouter is unavailable. Try again shortly." |
| `sk-smoke-timeout-1` | No answer for 45 seconds, longer than the app's timeout | `provider_timeout` | "OpenRouter did not respond in time. Try again shortly." |
| `sk-smoke-malformed-1` | A stream event that isn't JSON | `provider_malformed_stream` | "OpenRouter returned invalid stream data. Try again." |
| `sk-smoke-disconnect-1` | Part of a reply, then the connection drops | `provider_disconnected` | "The connection to OpenRouter was lost mid-reply. Try again." |
| `sk-smoke-cut-1` | Part of the reply, then it stops at the output token limit | (none; `cut_off` in the turn event) | The turn keeps "The harbour bell rings twice," and shows "The reply reached the output limit, so it may end early and its story updates were skipped." (#481) |
| `sk-smoke-cut_early-1` | The reply stops at the output token limit before any text | `provider_truncated` | "The reply was cut off at the output token limit. Raise the campaign's max output tokens, or try again." |
| `sk-smoke-flaky-1` | 503 on the first request for this key, then a reply | `provider_unavailable`, then none | The unavailable message; **Retry** then completes the turn. |
| `sk-smoke-hang-1` | Part of a reply, then nothing for 60 seconds | (none, or `provider_disconnected` once it gives up) | Used for the interruption steps below. |
| `sk-smoke-ok-1` | A normal reply: "The harbour bell rings twice, and the gate opens." It has no JSON object, so the app sends one follow-up for its updates (#694), which gets `{"proposals": []}` | (none; `object_missing` and `updates_recovered` in the turn event) | The turn completes, with no notice. |

In every case the key, the prompt and the player's input must not appear in what the player sees or in the app's log. A failed turn is not saved.

## App run

This checks that a release build shows these messages, and that it recovers an interrupted turn after the app is closed. Run it on a desktop build in direct mode before a release. A release Android build refuses plain HTTP, so it cannot reach the fake without a TLS front.

This procedure has not been rehearsed since the web build was dropped (ADR-010). Record anything that differs.

### 1. Start the fake on the computer

```sh
python tools/fake_openrouter.py --port 8765
```

It needs only Python's standard library. Run it from the repository root.

### 2. Build the app against the fake

`AZERPG_OPENROUTER_BASE_URL` points the app at the fake instead of OpenRouter. Use it only for this run: the OpenRouter key on the **Providers** page is sent there.

```sh
cd client
flutter run -d windows --release --dart-define=AZERPG_PROVIDER_MODE=direct --dart-define=AZERPG_OPENROUTER_BASE_URL=http://127.0.0.1:8765/api/v1
```

Use `-d linux` on Linux.

### 3. Play through the scenarios

1. Create a campaign.
2. For each row of the table, save the scenario key on OpenRouter's card on the **Providers** page, play a turn and check the message. It should match the table, followed by `(Request <id>)`.
3. After each failure, set the key back to `sk-smoke-ok-1`, press **Retry** and check that the turn completes.
4. After one failure, press **Dismiss** instead: the action is back in the input row and **Send** plays it once.
5. Check that the fake's terminal never prints a `sk-smoke-` key or the text you typed.

### 4. Interrupted turn and app restart

1. Set the key to `sk-smoke-hang-1` and play a turn. Wait for the first words to appear.
2. Close the app.
3. Open the app again and open the campaign with **Resume campaign**.
4. The app should say "A previous turn was interrupted. Retry to recover it."
5. Set the key to `sk-smoke-ok-1` and press **Retry**. The turn should complete once, with no duplicate in the history.
6. Close and reopen the app and resume the campaign. The history should be unchanged.

### 5. Record the result

Record the build command, the operating system and its version, and pass or fail for each step. For any failure, record the request ID the app showed. Do not record keys, prompts or campaign text.
