# A built-in local inference engine (#1036)

Research, 2026-12-22, with a PC run of small models the same day. No result from a phone yet.

The owner's scope, given after the first draft: Android is required; the local model is for campaign
(outline) and character or card requests, **not story turns**; models are at most 1 GB and are not
shipped in the APK.

## Recommendation

1. **Hold the feature until the phone results are in.** On a PC, small models can fill the app's
   reply formats when held to a schema, but what they write is mostly weak.
2. **Any local engine must constrain replies** to a JSON schema, not only ask for JSON.
3. **Do not build on `mthous72/jan`.** Read it for ideas.
4. **[`llamadart`](https://pub.dev/packages/llamadart)** (llama.cpp through Dart FFI) worked on
   Windows and builds for Android arm64.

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

## PC run

The app's own seven requests (outline, character, card repair, card split, sheet hints, lorebook
sorting, relationship) were recorded and each reply read back through the app's parsers. Q4_K_M
files, 8,192-token context, replies capped at 4,096 tokens, one reply per case. The run used the
PC's GPU, so its timings say nothing about a phone.

Without a constraint, no model returned an outline that was JSON. Held to any JSON object, none
returned the counts asked for. Held to a JSON schema (counts and required fields), all nine passed
the parser. Reading those outlines:

| Model | Download | Licence | Outline, read by a person |
| --- | --- | --- | --- |
| Gemma 3 1B | 806 MB | Gemma terms | The only usable one |
| LFM2.5 1.2B | 731 MB | LFM Open License | Thin; drifts into notes about itself |
| LFM2.5 350M | 229 MB | LFM Open License | Nonsense |
| Qwen3.5 0.8B | 533 MB | Apache 2.0 | Muddled |
| Granite 4.0 H 1B | 901 MB | Apache 2.0 | Filler about the act itself |
| Llama 3.2 1B | 808 MB | Llama 3.2 Community | Mostly the prompt's placeholders |
| Qwen3 0.6B | 397 MB | Apache 2.0 | Only the prompt's placeholders |
| Qwen2.5 0.5B | 491 MB | Apache 2.0 | Repeats itself |
| SmolLM2 360M | 271 MB | Apache 2.0 | Only the prompt's placeholders |

- **The Gemma, LFM and Llama licences are not open-source licences.** AzeRPG would link to the
  files, not ship them.
- **The outline parser accepts placeholders.** A reply whose titles are `<act title>` and so on is
  read as a valid outline. This applies to any provider.
- **Other requests:** held to a JSON object, character, sheet, split and relationship replies
  parsed for every model. Parsing is not correctness: no model sorted the three lorebook entries
  correctly, and the sheet hints read for one card were wrong.
- **Memory** on the PC ran from about 0.4 GB (the smallest) to 1.1 GB (the largest).

## Speed on a phone

Not measured yet. A test app (separate from AzeRPG) downloads Gemma 3 1B, LFM2.5 1.2B or
Qwen3.5 0.8B, checks its hash, runs the seven requests and shares the timings and replies. Its APK
is 17.5 MB with compressed native libraries (42 MB without), CPU backend only.

## Other things a feature would need

- **Download:** opt-in, size shown first, mobile-data warning, pinned files checked by hash. The
  on-device Kokoro voice (ADR-023) already does all of this.
- **Memory:** a model and Kokoro loaded together may be too much for a phone.
- **Content:** a local model has no provider filter. The protected safety layer would be the only
  control, so test it, including the adults-only rule, with each model offered.
- **Settings:** the model's context must reach `context_fit`, and the output limit stays small.
- **Play Store** (on hold): generative AI apps need in-app reporting (#656).

## Next

1. Run the test app on the Pixel 7 Pro and record load time, time per request and peak memory.
2. Decide whether an outline that takes that long, at Gemma 3 1B's quality, is worth offering.

## Sources

- `mthous72/jan` at `49a84bd`: `src-tauri/plugins/tauri-plugin-llamacpp`, `src-tauri/Cargo.toml`,
  `package.json`, `LICENSE`.
- [llamadart](https://github.com/leehack/llamadart) and [pub.dev](https://pub.dev/packages/llamadart).
- [llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases), build b13638 asset sizes.
- Hugging Face model and file listings for the models above (GGUF files from `unsloth` and
  `bartowski`).
- [PocketPal engine leaderboard](https://pocketpal.dev/leaderboard/engines), as summarised by a web
  search; check the figures there before relying on them.
