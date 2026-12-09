# Release recovery smoke

Checks what a release does when OpenRouter fails, disconnects or recovers, and when the backend restarts in the middle of a turn. There are two parts:

- **Automated (backend).** The released backend runs in its own process against a fake OpenRouter. It runs on every `pytest` run and in CI.
- **Device run (client).** A release build of the app is pointed at the same fake, and a tester follows the steps below.

## What the player should see

The fake OpenRouter (`backend/tools/fake_openrouter.py`) picks its behaviour from the API key: `sk-smoke-<scenario>-<anything>`. The error code is what `turn_stream` and `turn_generation` log (see [observability.md](observability.md)).

| Scenario key | What happens | Error code | The player sees |
|---|---|---|---|
| `sk-smoke-auth-1` | 401, with a body that quotes the key and the prompt | `provider_auth` | "OpenRouter rejected the key. Check it in OpenRouter settings." |
| `sk-smoke-payment-1` | 402 | `provider_payment_required` | "Your OpenRouter account is out of credit. Add credit and try again." |
| `sk-smoke-rate_limit-1` | 429 on every request | `provider_rate_limited` | "OpenRouter is limiting requests. Wait a moment and try again." |
| `sk-smoke-unavailable-1` | 503 on every request | `provider_unavailable` | "OpenRouter is unavailable. Try again shortly." |
| `sk-smoke-timeout-1` | No answer within the backend's timeout | `provider_timeout` | "OpenRouter did not respond in time. Try again shortly." |
| `sk-smoke-malformed-1` | A stream event that isn't JSON | `provider_malformed_stream` | "OpenRouter returned invalid stream data. Try again." |
| `sk-smoke-disconnect-1` | Part of a reply, then the connection drops | `provider_disconnected` | "The connection to OpenRouter was lost mid-reply. Try again." |
| `sk-smoke-cut-1` | The reply stops at the output token limit | `provider_truncated` | "The reply was cut off at the output token limit. Raise the campaign's max output tokens, or try again." |
| `sk-smoke-flaky-1` | 503 on the first request for this key, then a reply | (none) | The turn completes; the backend retried once. |
| `sk-smoke-hang-1` | Part of a reply, then nothing for 60 seconds | (none, or `provider_disconnected` once it gives up) | Used for the interruption steps below. |
| `sk-smoke-ok-1` | A normal reply: "The harbour bell rings twice, and the gate opens." | (none) | The turn completes. |

In every case the key, the prompt and the player's input must not appear in what the player sees or in the backend log. A failed turn is not saved.

## Automated run

`backend/tools/release_smoke.py` does the following:

1. It starts the fake OpenRouter.
2. It starts the backend with `python -m uvicorn app.main:create_app --factory`, the same command a deployment uses. The backend runs in its own process, with a file database, backend provider mode, a 1.5-second provider timeout and one retry.
3. It creates characters and a campaign over HTTP, then plays one turn per failure scenario. For each turn it checks the error code, that the message contains the advice in the table, and that no key, prompt text or traceback reaches the player.
4. It checks the `flaky` retry, then a normal turn after all the failures.
5. It starts a turn with the `hang` key and kills the backend process as soon as the first text arrives, as a crash would. It then:
   - restarts the backend on the same database and checks the campaign and earlier turns are still there;
   - retries the interrupted turn with the same turn ID and checks that it completes;
   - retries again with no key and checks the saved turn is replayed without a new request;
   - checks the turn was saved exactly once.
6. It searches the backend's whole log, written at `DEBUG` level, for the keys and the player's input.

Run it:

```sh
cd backend
python tools/release_smoke.py --report release-smoke.json
```

It prints `PASS` or `FAIL` for each check and exits non-zero on any failure. `--workdir <folder>` keeps the database and `backend.log` for inspection. `tests/test_release_recovery_smoke.py` runs the same checks under `pytest`, so the normal backend test run includes it. It takes about 15 seconds.

In CI, the `quality` workflow's backend job runs it and uploads `release-smoke.json` as the `release-recovery-smoke` artifact. While GitHub Actions is turned off, the `pytest` run before merging covers it.

## Device run

This checks the client side: the release build shows these messages, and it recovers an interrupted turn after the app is force-stopped. Run it before a release, on each platform being released.

### 1. Start the fake and the backend on a computer

```sh
cd backend
python tools/fake_openrouter.py --port 8765
```

In a second terminal:

```sh
cd backend
AZERPG_PROVIDER_MODE=backend \
AZERPG_OPENROUTER_BASE_URL=http://127.0.0.1:8765/api/v1 \
AZERPG_OPENROUTER_TIMEOUT=10 \
python -m uvicorn app.main:create_app --factory --host 127.0.0.1 --port 8000
```

On Windows PowerShell, set each variable with `$env:NAME = "value"` first.

### 2. Build the app in backend mode

The app sends a key over plain HTTP only to a server on the same machine. The device therefore has to reach the backend as `localhost`, never as the computer's network address.

- **Windows, Linux or macOS desktop:**

  ```sh
  cd client
  flutter build windows --release --dart-define=AZERPG_PROVIDER_MODE=backend --dart-define=AZERPG_API_URL=http://localhost:8000
  ```

  Use `linux` or `macos` in place of `windows` on those platforms. Run the built app on the same computer.
- **Android:**
  1. Forward the device's port to the computer with `adb reverse tcp:8000 tcp:8000`.
  2. Build with the same two `--dart-define` flags (`flutter build apk --release ...`).
  3. Android release builds refuse plain HTTP by default. For this smoke build only, allow it for `localhost`: add a network security config that permits cleartext for the `localhost` domain, and reference it from `AndroidManifest.xml`.

  Do not ship that build. The Android steps have not yet been checked on a device; record what you find.

### 3. Play through the scenarios

1. Create a campaign.
2. For each row of the table, enter the scenario key in **OpenRouter settings**, play a turn and check the message. It should match the table, followed by `(Request <id>)`.
3. After each failure, set the key back to `sk-smoke-ok-1`, press **Retry** and check that the turn completes.
4. Check that the backend terminal never prints a `sk-smoke-` key or the text you typed.

### 4. Interrupted turn and app restart

1. Set the key to `sk-smoke-hang-1` and play a turn. Wait for the first words to appear.
2. Force-stop the app: on Android, `adb shell am force-stop <package>`; on desktop, end the process.
3. Wait for the backend to give up on the hung reply, about 10 seconds. Then relaunch the app and open the campaign with **Resume campaign**.
4. The app should say "A previous turn was interrupted. Retry to recover it."
5. Set the key to `sk-smoke-ok-1` and press **Retry**. The turn should complete once, with no duplicate in the history.
6. Restart the backend (Ctrl+C, then start it again) and resume the campaign. The history should be unchanged.

### 5. Record the result

For each platform, record the build command, the device or OS version, and pass or fail for each step. For any failure, record the request ID the app showed and the matching backend log lines (search for that `request_id`). Do not record keys, prompts or campaign text.
