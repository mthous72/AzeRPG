# A built-in local inference engine (#1036)

Research, 2026-12-22. Nothing was built or run: no model has played an AzeRPG turn for this note.

## Recommendation

1. **Worth a spike, not yet a feature.** Whether it is usable depends on two things nobody has
   measured: speed on a phone, and whether a small model follows AzeRPG's reply format.
2. **Do not build on `mthous72/jan`.** Read it for ideas.
3. **Spike [`llamadart`](https://pub.dev/packages/llamadart)** (llama.cpp through Dart FFI) on the
   Pixel 7 Pro and a Windows PC. It is the one option found that could serve Android, Windows and
   Linux from one code path.
4. **If phones are too slow, ship desktop only** by running llama.cpp's own `llama-server` beside
   the app, or keep the current answer (the player runs Ollama or LM Studio).

## What the engine has to handle

Measured on the long fixture campaign (`fixtures/campaigns/long-campaign`, the prompt after turn 40):

| Part | Tokens (`estimateTokens`) |
| --- | --- |
| System message | 2,971 |
| of which the same every turn | 2,523 |
| Campaign, characters, scene | 1,079 |
| Story so far and recent turns | 1,504 |
| Whole prompt | about 5,600 (6,458 with the app's 15% margin) |

With the lowest output limit of 1,024, a local model needs **a context of at least 8,192 tokens**.
At 4,096 the turn would fail: the prompt is about 4,700 even with no history.

The reply must also be one JSON object with narration and state proposals. llama.cpp can constrain
output to a schema, which should fix the form, not the quality of what is in it.

## The `jan` fork

The fork has no commits of its own; it is `janhq/jan` as of the copy read here (`49a84bd`).

- **Wrong shape.** Jan is a Tauri app (Rust and a web front end). AzeRPG is Flutter. The app, its
  extensions and its model manager do not carry over.
- **The engine is separable in principle.** `jan-llama-worker` is its own process that links
  llama.cpp and serves an OpenAI-style API on loopback. But it lives inside a Tauri plugin crate,
  and we would have to compile it and llama.cpp ourselves for every platform and GPU backend
  (its build script is about 1,300 lines). This PC is our only build machine.
- **No phone engine.** Jan's Android build uses the `mobile` feature set, which does not include
  the engine.
- **Licence:** Apache 2.0, so parts may be reused with notices.

Worth borrowing as design:

- The engine in its own process, because a llama.cpp assertion aborts the whole process.
- The access token passed in an environment variable, never on the command line.
- llama.cpp pinned by commit.
- Checking the model against the device's memory before loading it.

## Engine options

| Option | Android | Windows, Linux | A crash takes the app down | Work | Main risk |
| --- | --- | --- | --- | --- | --- |
| `llamadart` | Yes (CPU; Vulkan experimental) | CPU, Vulkan | Yes | A new `ChatClient`, model download | One main maintainer, pre-1.0 |
| `llama-server` beside the app | Not practical | CPU, Vulkan | No | Process handling; the existing client talks to it | No phones |
| Fork Jan's worker | No | All | No | Large: Rust, C++ builds, our own binaries | Upkeep |
| Stay with Ollama / LM Studio | No | Yes | No | None | The player sets it up |

- **`llamadart`:** MIT, 0.35.0 (2026-12-21), 126 releases since January 2026, full pub score. Its
  build hook downloads prebuilt native libraries, so we would be trusting one maintainer's
  binaries: pin the version and check what it fetches. Android shipping size is not known.
- **`llama-server`:** MIT. The official Windows and Linux Vulkan archives are about 29 MB each. The
  Android archive is 84 MB, and Android does not let an app run a downloaded executable.
- Also seen: `llm_llamacpp` (MIT, much less used) and `llama_cpp_dart` (MIT, last published
  January 2026). `fllama` on pub.dev has one release, from 2024.

## Models

Sizes are the Q4_K_M files; licences are what Hugging Face lists for the original model. None has
been tried with AzeRPG.

| Model | Download | Licence | Likely home |
| --- | --- | --- | --- |
| Qwen3.5 4B | 2.7 GB | Apache 2.0 | Phone |
| Gemma 4 E2B | 3.1 GB | Apache 2.0 | Phone |
| Gemma 4 E4B | 5.0 GB | Apache 2.0 | High-end phone, laptop |
| Qwen3.5 9B | 5.7 GB | Apache 2.0 | PC with 8 GB of GPU memory |
| Mistral Nemo 12B | 7.5 GB | Apache 2.0 | PC with 12 GB of GPU memory |

## Speed on a phone

This is the main doubt. The best published figures found are PocketPal's
[engine leaderboard](https://pocketpal.dev/leaderboard/engines): a Pixel 9 on CPU reads a Gemma 3
**1B** prompt at about 300 tokens a second and writes about 19.

Extrapolating, **not measured**, to a 4B model at a third to a quarter of that: about 75 to 100
read and 5 to 7 written a second. For the prompt above and a 400-token reply:

| | Reading | Writing | Whole turn |
| --- | --- | --- | --- |
| First turn | 56 to 75 s | 57 to 80 s | about 2 to 2.5 minutes |
| Later, if the fixed 2,523 tokens stay cached | 31 to 41 s | 57 to 80 s | about 1.5 to 2 minutes |

The Pixel 7 Pro is older than the phone measured. A GPU or NPU backend could be much faster, but
`llamadart` marks Android Vulkan experimental.

A PC with a suitable GPU should be comfortable; that is also unmeasured.

## Other things a feature would need

- **Download:** opt-in, size shown first, mobile-data warning, pinned files checked by hash. The
  on-device Kokoro voice (ADR-023) already does all of this.
- **Memory:** a model and Kokoro loaded together may be too much for a phone.
- **Content:** a local model has no provider filter. The protected safety layer would be the only
  control, so test it, including the adults-only rule, with each model offered.
- **Settings:** the model's context must reach `context_fit`, and the output limit stays small.
- **Play Store** (on hold): generative AI apps need in-app reporting (#656).

## The spike

Two days or so, throwaway code, no paid model calls.

1. A test screen or command that loads a GGUF with `llamadart` and sends the long fixture's prompt.
2. On the Pixel 7 Pro and a Windows PC, for Qwen3.5 4B and Gemma 4 E2B (and a 9B or 12B on the PC),
   record: load time, peak memory, reading and writing speed, time for a second turn with the fixed
   text cached, and the app size added.
3. Play 20 turns and count replies that are not valid, and proposals the engine rejects. Read the
   narration for third person and for speaking as the player.

Suggested bar to go on (to agree before the spike):

- A later turn under 60 seconds on the phone, with the first words under 30.
- At least 19 of 20 replies valid.
- No crash or out-of-memory kill.

## Questions for the owner

1. Is Android required, or would a desktop-only local model be worth having?
2. What wait per turn is acceptable on a phone?
3. Is a 3 GB download acceptable to offer?

## Sources

- `mthous72/jan` at `49a84bd`: `src-tauri/plugins/tauri-plugin-llamacpp`, `src-tauri/Cargo.toml`,
  `package.json`, `LICENSE`.
- [llamadart](https://github.com/leehack/llamadart) and [pub.dev](https://pub.dev/packages/llamadart).
- [llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases), build b13638 asset sizes.
- Hugging Face model and file listings for the models above (GGUF files from `unsloth` and
  `bartowski`).
- [PocketPal engine leaderboard](https://pocketpal.dev/leaderboard/engines), as summarised by a web
  search; check the figures there before relying on them.
