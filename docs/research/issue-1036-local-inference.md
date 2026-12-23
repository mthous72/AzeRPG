# A built-in local inference engine (#1036)

Research, 2026-12-22, with runs of small models on a PC and a Pixel the same day.

The owner's scope, given after the first draft: Android is required; the local model is for campaign
(outline) and character or card requests, **not story turns**; models are at most 1 GB and are not
shipped in the APK.

## Recommendation

1. **Do not build it yet, with models of 1 GB or less.** On the Pixel the wait is bearable, but
   what the best model wrote is weak: see [Pixel run](#pixel-run). Players keep Ollama or LM Studio.
2. **Look again when a better model fits in 1 GB**, by running the same seven requests.
3. **Any local engine must constrain replies** to a JSON schema, not only ask for JSON.
4. **Do not build on `mthous72/jan`.** Read it for ideas.
5. **[`llamadart`](https://pub.dev/packages/llamadart)** (llama.cpp through Dart FFI) worked on
   Windows, an Android emulator and the Pixel. It is the engine to use if the feature goes ahead.

**Update, same day:** the first five points are about models of 1 GB or less. The owner then raised
the limit to 1.5 GB and asked about the campaign screen: see
[Second round](#second-round-the-campaign-screen).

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

## Pixel run

Gemma 3 1B (Q4_K_M, 806 MB) on the owner's Pixel, CPU only, through a separate test app. One run.
The outline was held to a JSON schema, the other requests to any JSON object. Loading took 3.6 s
and memory peaked at 1.8 GB. All seven replies passed the app's parsers.

| Request | Time | Content, read by a person |
| --- | --- | --- |
| Outline (one act) | 3 min 15 s | Weak rough draft: see below |
| Character | 13 s | Reasonable, but left out the concept's secret signalling to smugglers |
| Card split | 31 s | Good: copies the card faithfully |
| Card repair | 28 s | Bad: made up six ability scores and proposed no goals |
| Sheet hints | 19 s | Bad: a harbourmaster as a half-elf criminal ranger |
| Lorebook sorting | 17 s | One of three right (all called places) |
| Relationship | 19 s | Right |

- **Speed:** about 47 tokens a second read and 10 written on the outline.
- **The outline** barely addresses the brief, leaves out the character's brother, puts both scenes
  in the same tavern and decides what the player character does. Some texts stop mid-word at the
  240-character limit of the test's schema.
- **A longer outline** is written one act at a time, so three acts would take about 10 minutes or
  more. That is an estimate, not measured.
- **The test app's APK** was 17.5 MB with compressed native libraries (42 MB without).
- Not measured: battery use, heat, and the other two models on the phone.

## Second round: the campaign screen

The first round never ran the campaign screen's **fill** and per-field **regenerate**. This round
did, with the app's own request for both, on three made-up characters (a harbourmaster, an
estranged childhood friend, a station engineer). One run each, judged by reading.

### PC, with the app's prompt

| Model | Size | What it wrote |
| --- | --- | --- |
| Gemma 3 1B Q4_K_M | 806 MB | Fluent but ignored the card; some regenerated premises were one line |
| Qwen3.5 2B Q2_K_XL | 967 MB | Long and rambling; invented ghosts and creatures |
| Qwen3.5 2B IQ3_XXS | 932 MB | Calmer, but basic facts wrong |
| LFM2 2.6B Q4_0 | 1.48 GB | Mostly on the card's setting; drafts to edit |
| Qwen3.5 2B Q5_K_M | 1.44 GB | Mostly on the card's setting; drafts to edit |

Squeezing a 2B model under 1 GB did not help. None of the models chose a relationship campaign for
the childhood friend. LFM2's licence is not open source; Qwen's is Apache 2.0.

A published "character card creator" agent skill was also read (not installed) and its prompt given
to both 1.5 GB models. They wrote 1,400 to 1,900 tokens against 110 to 510, in fields AzeRPG does
not read, with contradictions.

### Pixel, Qwen3.5 2B Q5_K_M, app's prompt

CPU only, 4,096-token context, replies held to a JSON schema. All seven replies passed the app's
readers.

| | |
| --- | --- |
| Full fill | 38 to 45 s |
| Premise regenerate | 32 to 40 s |
| Character from a concept | 21 s |
| Model load | 10 s |
| Peak memory | 3.2 GB |

Of six fills, one needed only light edits, two needed rework and three were not worth keeping:
invented bandits and magic, the player renamed, the card's main character left out. The character
was usable, apart from a broken goal.

### PC, one short request per field

Qwen3.5 2B Q5_K_M, the same three cards as plain text, one field per request, with a rule to use
only what the card says. Each field was written at temperature 0.3 and 0.8.

- **At 0.3** 11 of the 12 titles, premises, tones and world rules could be kept with at most a small
  edit. All three premises were close to their cards.
- **At 0.8** it invented again (a guild rule, stairs, a crew member's death).
- **Campaign type** was "adventure" all six times, wrong for the childhood friend. The model should
  not make this choice; ask the player, or decide it some other way.

Not tried: this prompt on a phone, relationship start, play style, cards with lorebooks, or filling
around text the player already wrote. By the Pixel's speeds a full fill would take about a minute
and one field about 20 s; that is an estimate.

### Where it stands

A local fill looks possible with a 2B model at about 1.5 GB, short per-field prompts and a low
temperature. It needs about 3 GB of free memory, which many phones will not have. Three cards,
written for this test, are too few to decide on.

## Other things a feature would need

- **Download:** opt-in, size shown first, mobile-data warning, pinned files checked by hash. The
  on-device Kokoro voice (ADR-023) already does all of this.
- **Memory:** a model and Kokoro loaded together may be too much for a phone.
- **Content:** a local model has no provider filter. The protected safety layer would be the only
  control, so test it, including the adults-only rule, with each model offered.
- **Settings:** the model's context must reach `context_fit`, and the output limit stays small.
- **Play Store** (on hold): generative AI apps need in-app reporting (#656).

## Open decision

Whether a local model that is only fit for character drafts and card splitting is worth an engine,
a model download and their upkeep. This note recommends not.

## Sources

- `mthous72/jan` at `49a84bd`: `src-tauri/plugins/tauri-plugin-llamacpp`, `src-tauri/Cargo.toml`,
  `package.json`, `LICENSE`.
- [llamadart](https://github.com/leehack/llamadart) and [pub.dev](https://pub.dev/packages/llamadart).
- [llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases), build b13638 asset sizes.
- Hugging Face model and file listings for the models above (GGUF files from `unsloth` and
  `bartowski`).
- [PocketPal engine leaderboard](https://pocketpal.dev/leaderboard/engines), as summarised by a web
  search; check the figures there before relying on them.
