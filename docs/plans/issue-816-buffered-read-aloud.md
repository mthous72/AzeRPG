# Issue #816: buffer long replies for network read-aloud without skipping text

Builds on #813 (clip player and cache) and #815 (speech server). Not #771: a reply that is still
streaming is never read.

## Scope shipped here

- **One clip ahead** in `ClipSpeechEngine` (`prefetchAhead`, on for the speech server only). When
  a clip begins to play, the next piece is requested. A shared in-flight map, keyed by the clip's
  cache digest, means a piece is never requested twice: the piece that needs a clip joins the
  request already made. A cached next piece is not requested.
- **Short first request.** For the server, a first sentence over 160 characters is cut once (at a
  comma, semicolon or colon, else a space) so audio starts sooner (`splitFirstPiece`).
- **Buffering state.** `SpeechService.bufferingKey` is the wait for a clip after audio has played;
  the wait before the first audio stays Loading. The button says "Buffering, tap to stop".
- **Own timeout.** Unchanged and kept separate: `serverPrepareTimeout` guards synthesis and fails
  at that sentence (never advances); the playback watchdog starts only when audio begins.
- **Cancel.** `CancellableClipSource` (the speech server implements it with an abortable HTTP
  request). `stop()` and a new passage cancel every request in flight and drop their results.
- **Failure choices.** `SpeechProblem` gains `resumeAt` and `remainder`. **Retry**
  (`SpeechService.retry`) reads on from the failed sentence with the passage's own pieces and
  voices; **Use device voice** reads only the remainder; dismissing the message is **Stop**. A
  failed prefetch keeps its error until its piece is reached, so the current clip finishes first,
  and nothing retries by itself.
- **Benchmark tooling**, `test/read_aloud_benchmark_test.dart` and
  `test/support/read_aloud_benchmark.dart`: the numbered fixture, a buffering model (startup
  delay, longest gap, real-time factor, memory, cache growth) and a manual run against a real
  server.

## Not in this change

- **The hardware run** on the RTX A4500 laptop with a real Kokoro-FastAPI, with the recorded
  numbers. Orpheus is out: the speech server work settled on Kokoro only, and nothing here claims
  Orpheus works. Done in #946: real-time factor 0.022, no gaps, one clip ahead is enough; see
  [the results](../research/issue-946-read-aloud-benchmark.md).
- **A deeper queue.** The issue allows one clip ahead in the first version, and a deeper one only
  after the measured gaps. Cloud voices (paid) are not read ahead: stopping would waste a paid
  clip.

## Tests

| Criterion | Test |
|-----------|------|
| Starts before all clips are ready; each sentence once; bare final fragment kept | `buffered_read_aloud_test.dart` (service, server) |
| At most one clip ahead | engine group: requests are `['One.','Two.']`, then `Three.` only when Two plays |
| Late clip shows Buffering and waits | service test and the cloud-engine button test |
| Stop during fetch, playback and buffering | three service tests; no request after Stop |
| Numbered fixture, every sentence once, in order | `read_aloud_benchmark_test.dart`, 590 sentences through the service |
| Slow synthesis, late response, failure midway | deadline, late-clip and failure-midway tests; Retry and Use device voice |
| Cancel on the server | `synthesizeCancellable` closes the connection (abortable request) |
