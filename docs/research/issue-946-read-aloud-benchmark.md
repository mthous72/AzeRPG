# Read-aloud buffering benchmark on Kokoro-FastAPI (#946)

The hardware run left open by #816. The question: is one clip made ahead enough for a long
passage, or does read-aloud need a deeper queue?

**Decision: one clip ahead is enough on Kokoro-FastAPI.** Synthesis runs at about 1/45 of real
time, so the next clip is ready long before the current one ends. No follow-up issue for a deeper
queue.

## Setup

| Item | Value |
|---|---|
| Date | 2026-12-18 |
| Machine | Windows 11 laptop, NVIDIA RTX A4500 Laptop GPU (16 GB) |
| Server | Kokoro-FastAPI v0.10.0, `ghcr.io/remsky/kokoro-fastapi-gpu:latest` in Docker, `http://127.0.0.1:8880/v1` |
| Profile | model `kokoro`, voice `af_heart`, speed 1.0, WAV |
| Server state | Container freshly started; the first sentence was the first synthesis request |
| Command | `AZERPG_BENCH_URL=http://127.0.0.1:8880/v1 AZERPG_BENCH_MODEL=kokoro AZERPG_BENCH_VOICE=af_heart flutter test test/read_aloud_benchmark_test.dart` (run from `client/`) |

The test asks the server for each sentence in order, one at a time, through the real
`SpeechServerClipSource`, then replays the measured times through the one-clip-ahead model in
`test/support/read_aloud_benchmark.dart`. All 9 tests in the file passed, including the full
590-sentence fixture played through `SpeechService` in order.

## Results

| Measure | Value |
|---|---|
| Fixture | 590 sentences, 6,292 words, 36,063 characters |
| Token estimate | ~9,016 tokens (characters / 4; the client has no tokenizer) |
| Startup delay | 0.36 s |
| Longest audible gap | 0.00 s |
| Total gap / gaps over 0.25 s | 0.00 s / 0 |
| Real-time factor | 0.022 |
| Peak clip bytes held | 613,898 (about 0.6 MB: the clip playing and the one ahead) |
| Cache growth | 137,900,928 bytes (about 132 MiB) |
| Process memory growth | 3,604,480 bytes (about 3.4 MiB) |

The whole run took about one minute of synthesis for about 48 minutes of audio.

## Reading the numbers

- **Real-time factor 0.022.** This is well below 1. A deeper queue only helps when synthesis is
  slower than playback, or when single clips spike. Neither happened: no gap above zero in 589
  transitions.
- **Startup 0.36 s.** This includes the first synthesis after the container started, so the
  first sentence is heard almost immediately.
- **Memory.** One-clip-ahead holds at most about 0.6 MB of audio. Process memory barely moved.
- **Cache growth.** A 9,000-token passage writes about 132 MiB of WAV to the clip cache. The cache
  is capped at 200 MiB and evicts least-recently-used clips (`ClipCache.defaultMaxBytes`), so this
  is bounded. However, one very long passage fills most of the cache by itself. No action is
  needed for buffering. If cache churn becomes a problem, compressed clips would address it, and
  that would be a separate issue.

## Listening check

The issue also asks for one listen in the app with the speech server selected: every numbered
sentence plays once, in order. The automated part of that is covered: the fixture test drives all
590 sentences through `SpeechService` and checks each request once, in order. The real server also
returned a valid clip for every sentence in order. The listen itself needs a person and is
recorded on the PR as a manual check.

## Not covered

- Orpheus-FastAPI: out of scope, since the speech server work is Kokoro-only (#815).
- Other voices, speeds and compressed formats; a server on another machine over Wi-Fi (network
  latency adds to startup and to each synthesis, but at a 0.022 factor there is a large margin).
