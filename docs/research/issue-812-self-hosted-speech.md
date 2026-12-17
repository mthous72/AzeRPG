# Self-hosted speech endpoints for read-aloud (#812)

Research for issue #812. It changes no AzeRPG code. Date: 2026-12-17. Machine: RTX A4500 Laptop GPU (16 GB), NVIDIA driver 597.34, Windows 11.

All results below are live: real servers, real requests, on this machine. Nothing is mocked. Two tests use a stand-in and are marked "substitute".

**Listening result (2026-12-17, one listener, headphones):** `orpheus_cuda_long_tara.wav` and `orpheus_cuda_warm0_tara.wav` sound muffled. Every other sample was good and clear. The numbers elsewhere in this page (duration, sample rate, peak, RMS, silence ratio, header validity) did not predict this. See [Listening result](#listening-result).

## Short answer

The listening check is done (see [Listening result](#listening-result)). The recommendation below is final for Kokoro and for Orpheus's request shape. Orpheus's audio quality has one open question: the two muffled clips were both made with the CUDA decoder.

- **Kokoro-FastAPI works by configuration alone.** The app only has to send `response_format: "wav"` and read the voice list. The app's WAV check already accepts Kokoro's placeholder header.
- **Orpheus through LM Studio needs configuration plus care, not an adapter.** The request shape matches. But it is slower than real time, it ignores `speed`, `model` and bad voices, and it keeps working after the client leaves. A long timeout and a "no audio" check are needed. The app's WAV check already covers "no audio".
- **A small adapter-level code change is still needed for both**, because the OpenAI-compatible speech source (#815) does not exist yet. See [Profile switch](#does-changing-only-the-profile-switch-servers).

## Setup: what was tested

| | Orpheus-FastAPI via LM Studio | Kokoro-FastAPI | Chatterbox |
|---|---|---|---|
| Code | `Lex-au/Orpheus-FastAPI` commit `7bd4cfc` (2025-07-05) | `remsky/Kokoro-FastAPI` commit `b59f648`, `VERSION` 0.10.1-rc1 (`v0.8.0-rc1-172`) | Not tried |
| Model ID | `orpheus_tts` in LM Studio, from `mradermacher/Orpheus_TTS-GGUF`, file `Orpheus_TTS.Q4_K_S.gguf`, 3.8B, llama architecture | `kokoro-v1_0.pth` (Kokoro-82M v1.0), downloaded by the repo's script, 327 MB | n/a |
| Quantization | Q4_K_S (4 bit). The SNAC audio decoder runs outside LM Studio, in the bridge | None. PyTorch weights, as shipped | n/a |
| Runtime | LM Studio server, llama.cpp `win-x86_64-nvidia-cuda12-avx2@2.87.0`, CLI commit `f2451dc`. I loaded the model with context 4096 and 4 parallel slots | PyTorch `2.8.0+cu126`, CUDA true, Python 3.11 | n/a |
| Voice used | `tara` (also `leo`, `zac`) | `af_heart` (also `af_bella`, `am_adam`, `bm_george`) | n/a |
| Endpoint | `POST http://127.0.0.1:5005/v1/audio/speech` (bridge), which calls LM Studio `http://127.0.0.1:1234/v1/completions` | `POST http://127.0.0.1:8880/v1/audio/speech` | n/a |
| Bound to | `127.0.0.1` | `127.0.0.1` | n/a |

Everything lived under the scratch folder, with `uv venv --python 3.11` for each server. Nothing was installed system-wide. LM Studio had no model loaded when I started. I loaded `orpheus_tts` and unloaded it at the end, so LM Studio is as I found it.

### Chatterbox: not tried

I decided not to try `devnen/Chatterbox-TTS-Server`. The setup is not quick:

- The LM Studio file `chatterbox-multilingual` is a backbone only and cannot be used. The server needs its own multi-gigabyte download and its own PyTorch pins.
- The upstream repo was archived in August 2026.
- Its output carries a Perth watermark.
- Two servers already answer the question this issue asks. A third would not change the recommendation.

Revisit it only if neither server's voice is good enough after listening.

## Comparison table

Times are from this machine with other apps running (the GPU showed 3 to 40 percent use from other programs at rest, and about 1.1 GiB of VRAM in use before I started anything). Treat times as rough. Repeat runs of the same request varied by up to 1.5 times.

| | Orpheus-FastAPI (via LM Studio) | Kokoro-FastAPI |
|---|---|---|
| Request fields honored | `input`, `voice` (known names only) | `model`, `input`, `voice`, `response_format`, `speed`, `stream` |
| Fields ignored | `model` (any value, even `nope`, gives audio), `response_format` (`mp3` gave WAV), `speed` (the code never reads it). Extra fields are accepted | Extra fields such as `instructions` and `foo` are accepted and ignored |
| Response formats | WAV only. Canonical 44-byte header with true lengths. Sent in one piece | `mp3` (the default), `opus`, `aac`, `flac`, `wav`, `pcm`. WAV is streamed (chunked) with a placeholder header unless `stream: false` |
| Voice IDs | `GET /v1/audio/voices` gives `{"status":"ok","voices":["tara","leah","jess","leo","dan","mia","zac","zoe", ...]}`. 25 names, eight languages | `GET /v1/audio/voices` gives `{"voices":[{"id":"af_heart",...}],"default_voice":"af_heart"}`. 72 voices. OpenAI names such as `alloy` are mapped |
| Model IDs | None checked | `GET /v1/models` lists `tts-1`, `tts-1-hd`, `kokoro`, `gpt-4o-mini-tts` |
| Error: bad model | No error. Audio is returned | HTTP 400 `invalid_model` |
| Error: bad voice | No error. It falls back to `tara` and returns audio (HTTP 200) | HTTP 400 `validation_error`, with the list of voices |
| Error: bad format | No error. WAV is returned | HTTP 422 |
| Error: empty input | HTTP 400 `{"detail":"Missing input text"}` | HTTP 400 "Input contains no speakable text" |
| Error: missing `input` | HTTP 422 | HTTP 422 |
| Error: backend down | HTTP 200 with a 44-byte WAV that holds no audio, after about 12 s of retries (substitute test, see below) | Not applicable. It runs in the same process |
| Time to first audio, cold | 218 s (first request after loading the model into LM Studio, CPU decoder). The next request took 128 s. After a bridge restart with the CUDA decoder, 12 s | 2.2 s for the first request after start. Starting the server took about 58 s, of which a 24 s warm-up ran inside startup. First use of a British voice took 3.8 s |
| Time to first audio, warm | The whole clip: 8 to 15 s for a 4.4 to 5.6 s clip. Nothing is sent until generation is done | 0.27 to 0.60 s for a 4.7 s clip, then streamed |
| Generation time per audio second, warm | 1.9 to 2.8 s per audio second on short text. A 13.5 s clip took 72 s (5.4) and a 15.8 s clip took 47.6 s (3.0). Slower than real time every time | 0.06 to 0.12 on short text. 0.03 on a 150 s clip (4.4 s total) |
| Peak VRAM (whole GPU used, minus the 1.1 GiB before I started) | CPU decoder: about +2.4 GiB. CUDA decoder: about +2.8 GiB. LM Studio's own load was 2.1 GiB | About +1.2 GiB (2.3 GiB total) |
| Authentication | None. An `Authorization` header is ignored. The default bind is `0.0.0.0`. The web UI has `/save_config` and `/restart_server`, also unauthenticated | Optional bearer keys through the `API_KEYS` setting, off by default. An `Authorization` header is ignored when no keys are set. Default bind in the repo's script is `0.0.0.0` |
| Stops when the client leaves | No. It kept generating for about 45 s and wrote the file | Yes. No completion was logged, and the GPU went idle |

### Audio checks (numbers only)

All files are in the scratch folder `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\642403126642\scratchpad\tts\samples\`. They are not copied into the repo.

| File | Seconds | Rate | Peak | RMS | Silence ratio |
|---|---|---|---|---|---|
| `kokoro_warm0_af_heart.wav` | 4.73 | 24 kHz mono 16 bit | 0.41 | 0.050 | 0.47 |
| `kokoro_long_af_heart.wav` | 18.9 | same | 0.49 | 0.053 | 0.44 |
| `kokoro_vlong.wav` (2,616 characters) | 149.4 | same | n/a | n/a | n/a |
| `kokoro_bm_george.wav` | 5.33 | same | 0.34 | 0.060 | 0.36 |
| `kokoro_am_adam.wav` | 4.84 | same | 0.65 | 0.083 | 0.40 |
| `kokoro_af_bella.wav` | 4.87 | same | 0.43 | 0.058 | 0.47 |
| `orpheus_warm0_tara.wav` (CPU decoder) | 5.63 | 24 kHz mono 16 bit | 0.37 | 0.047 | 0.50 |
| `orpheus_leo.wav` | 4.10 | same | 0.64 | 0.105 | 0.36 |
| `orpheus_zac.wav` | 4.95 | same | 0.56 | 0.082 | 0.47 |
| `orpheus_cuda_warm0_tara.wav` (CUDA decoder) | 5.04 | same | 0.31 | 0.045 | 0.49 |
| `orpheus_cuda_long_tara.wav` | 13.5 | same | 0.33 | 0.042 | 0.50 |
| `orpheus_restored.wav` | 4.01 | same | 0.21 | 0.035 | 0.49 |
| `orpheus_outage_empty.wav` | 0.0 | 24 kHz mono 16 bit | n/a | n/a | n/a |

The silence ratio is the share of samples below 1 percent of full scale. About half of every clip is quiet by that measure. That is a number, not a verdict. Orpheus clips for the same sentence ranged from 4.35 to 5.63 s because the model samples its output.

## Per-test results

### Cold and warm timings

- **Kokoro:** cold start 58 s (model load plus a 24 s warm-up). First request 2.2 s. Warm requests 0.27 to 0.44 s. A new language pipeline (British voice) cost 3.8 s once.
- **Orpheus, CPU decoder (the state of `requirements.txt`):** first request 218 s, second 128 s, then 8 to 15 s. The log said "GPU acceleration: No".
- **Orpheus, CUDA decoder:** the first request after a bridge restart took 12 s (LM Studio was already warm). Warm 8.2 to 12.4 s for 4.4 to 5.2 s of audio. The CUDA decoder did not remove the slowness. The bottleneck is the language model, which produced about 56 tokens a second.
- The 2026-12-16 trial saw 157 s cold and 6.2 s for a 3.6 s clip (1.7 times real time). This run is slower. I did not find out why. The GPU was shared with other programs, and its clock was about 1.1 GHz.
- "Idle GPU" was not fully possible: other programs on this laptop kept the GPU busy at a low level. I did not close the user's programs.

### Failure: LM Studio stopped (substitute)

I did not stop the user's LM Studio server. I do not know its original start settings, and a restart could change them. Instead I ran a second copy of the bridge pointed at a dead port (`127.0.0.1:1235`). This is a substitute, not the real test.

- Fresh phrase "The lantern guttered and the bridge groaned beneath the weight of the wagon." through the dead bridge: **HTTP 200, 44 bytes, no audio, after 12.2 s.** The bridge logged "Connection error", retried twice, then "Token generation failed", and still saved an empty WAV. It does **not** fail clearly at the HTTP level.
- Same phrase through the working bridge: HTTP 200, 4.01 s of audio, 28.9 s (`orpheus_restored.wav`).
- The app's WAV check (`validateClip` in `client/lib/services/speech/wav_clip.dart`) rejects the empty file with "the clip has no audio". I ran that function, unchanged, on the samples. So the app would show a failure, not play silence. It would still wait about 12 s first.
- The criterion "with LM Studio stopped" is only met by the substitute. A person can repeat it with `lms server stop` and `lms server start` if they want the real test.

### Cancel mid-request

- **Kokoro:** a 2,616 character request was cut by the client after 1.7 s, with 49.8 s of audio already received. No "synthesis completed" line was logged for it, and GPU use fell to 0 within a second. The next request took 0.45 s. Cancel works.
- **Orpheus:** the client gave up at 6 s. The bridge went on to generate the whole clip. A new 692 KB file appeared 51 s after the request began. About 45 s of GPU and LM Studio time went to a clip nobody wanted. Cancel does not work. In the app, a stop or a skip would not free the server. It would queue behind the old work. With 4 parallel slots in LM Studio the next request would run beside it, slower.
- Note: Orpheus sends nothing until the clip is done, so a normal client cannot "cancel" by reading less. It can only drop the connection.

### WAV header and the PowerShell check

- **Kokoro** (streamed, the default): `RIFF` size and `data` size are both `0xFFFFFFFF`. The header also has a `LIST`/`INFO` chunk written by libavformat (`Lavf62.12.103`), so `data` starts at byte 58, not 36 or 44.
- With `"stream": false`, Kokoro writes true sizes (same `LIST` chunk). `kokoro_nostream.wav` reads as 4.726 s.
- **Orpheus:** canonical 44-byte header with true sizes.
- **The smoke test:** I searched the repo (`tools`, `scripts`, `docs`, all of `git log --all` file names) and found **no PowerShell speech smoke test.** The one the 2026-12-16 trial used was not committed. So I cannot say what it does. I tested two typical readers instead. Both scripts are in the scratch folder, not the repo:
  - A fixed-offset reader (data size at byte 40, as for a canonical 44-byte header) reads Kokoro as `0x0000001A` (the `LIST` chunk size) and reports 0 s.
  - A chunk-walking reader reads `0xFFFFFFFF` and reports 89,478.5 s, the figure in the trial.
  - Computing duration from the file length (`(length - header) / byteRate`) gives the right 4.726 s, once the header size is right.
  So any script that trusts the header is wrong for Kokoro's default WAV. That is a bug in the script, not in the server. I changed nothing.
- **The app handles all of these.** I ran `validateClip` unchanged on `kokoro_warm0_af_heart.wav` (4.725 s), `kokoro_nostream.wav`, `kokoro_vlong.wav` (149.4 s) and the Orpheus files. All pass. It walks the chunks, treats `0xFFFFFFFF` as "unknown" and rewrites the header with true lengths. It does not play the file. Whether the audio player then plays it cleanly is for a device test (#813 has one).

### Does changing only the profile switch servers?

Not yet, and the reason is in the app, not in the servers. Read-only, from `client/lib/services/speech/clip_speech_engine.dart` and `wav_clip.dart` on main:

- The app has the seam: a `ClipSource` (profile, format, `voices()`, `synthesize()`) and a `ClipProfile` (id, revision, model, voice, settings). There is no OpenAI-compatible `ClipSource` on main yet. That is #815. There is nothing to configure today.
- Once #815 exists, URL, model and voice are the only things that differ between the two servers' requests. The request body `{"model","input","voice","response_format":"wav"}` works on both.

Code the #815 source needs, so that a profile edit is enough:

1. **Always send `response_format: "wav"`.** Kokoro's default is MP3, and `ClipFormat` only knows WAV.
2. **Parse both voice lists.** Orpheus: `voices` is a list of strings. Kokoro: `voices` is a list of objects with `id`. Or let the player type a voice name.
3. **Allow a long timeout and no streaming read.** Orpheus can take over 200 s on the first call and sends nothing until done. Kokoro answers in under a second.
4. **Treat the 200 with an empty WAV as a failure.** `validateClip` already does. Show a message that says the speech server is down.
5. **Know that `speed` does nothing on Orpheus.** The cache key includes `speed`, so each speed makes a new, identical clip. Either hide the speed control for a profile that ignores it, or change speed in the player.
6. **A bad voice name is silent on Orpheus.** The app should check the voice against the list before it asks.
7. **Optional bearer key.** Send `Authorization: Bearer <key>` when a key is set, from the secure key store. Neither server needs one by default.
8. **Cancel.** Dropping the connection stops Kokoro. It does not stop Orpheus. Nothing in the app can fix that, so the app should avoid starting work it will drop, for example by preparing only the next passage.

No adapter per server is needed for the request itself. The differences are in limits and failure behavior, which a profile can carry as settings (timeout, speed supported, voice list shape).

## Setup traps

- **Python.** The machine has only 3.12 and newer. Orpheus-FastAPI needs 3.8 to 3.11. `uv venv --python 3.11` fixed it with no system install.
- **Kokoro installs CPU PyTorch.** `uv pip install -e ".[gpu]"` gave a CPU wheel. The log said "Initializing on cuda" with "CUDA: False". Fix: install `torch==2.8.0` from `https://download.pytorch.org/whl/cu126` first, then `-e .`. Check `torch.cuda.is_available()`.
- **Orpheus also gets CPU PyTorch.** `requirements.txt` does not pin torch. The bridge installed `2.15.0+cpu`, and the SNAC decoder ran on the CPU ("GPU acceleration: No"). I reinstalled `torch==2.8.0` from the cu126 index. This did not make it faster, because the language model is the limit, but it removes the CPU load.
- **Orpheus `.env` beats the environment.** On first start the bridge writes `.env` from the environment, then `load_dotenv(override=True)` makes `.env` win. My second bridge on port 5006 started on 5005 instead, next to the first. Windows allowed both to bind. Fix: each bridge needs its own folder with its own `.env`.
- **Orpheus reloader.** `app.py` runs uvicorn with `reload=True`. With the venv inside the app folder, WatchFiles saw the venv change and restarted the server during startup. Put the venv outside the app folder, or expect one restart. It also means three processes per bridge to stop.
- **Orpheus defaults to `0.0.0.0`.** Set `ORPHEUS_HOST=127.0.0.1`. `ORPHEUS_API_URL` must be the full `/v1/completions` URL. `ORPHEUS_MODEL_NAME` must be the LM Studio model ID (`orpheus_tts`).
- **Orpheus timeout.** The default `ORPHEUS_API_TIMEOUT` of 120 s is shorter than the cold first request. I used 300.
- **Ports.** Orpheus-FastAPI uses 5005. Kokoro-FastAPI uses 8880, the same as the Qwen3-TTS wrapper.
- **Kokoro `stream` default is true,** and the default format is MP3. A request without `response_format` returns MP3.
- **A Windows quirk.** After a process tree was stopped, `netstat` kept showing a listener for a dead parent until its multiprocessing child was stopped too. Stop the whole tree by PID.
- **Kokoro download script.** It printed a digest warning for the optional "inno tuner" config. The main model downloaded fine and is unaffected.
- **Bash `nohup`.** Starting the server with `nohup ... &` in the Bash tool produced a second, hidden copy a minute later. Start servers once, from PowerShell, and record the PID.

## Listening result

One listener, on headphones, 2026-12-17. The listener named two files as muffled and said every other file was good and clear.

| Item | Result |
|---|---|
| Kokoro `af_heart` (`kokoro_warm0_af_heart.wav`, `kokoro_long_af_heart.wav`) | Good and clear |
| Other Kokoro voices (`bm_george`, `am_adam`, `af_bella`, `alloy`) | Good and clear |
| Kokoro `speed: 1.5` (`kokoro_speed15.wav`) | Good and clear |
| Orpheus `leo` and `zac` | Good and clear |
| Orpheus `tara`, CPU decoder (`orpheus_warm0_tara.wav`) | Good and clear |
| **Orpheus `tara`, CUDA decoder (`orpheus_cuda_warm0_tara.wav`, `orpheus_cuda_long_tara.wav`)** | **Muffled** |

What this suggests, and what it does not prove:

- Kokoro sounds fine in every sample, so Kokoro is good enough for narration.
- Orpheus can sound clear. The muffled files are the two made with the CUDA decoder. The CPU-decoder `tara` clip was clear. The cause may be the decoder path and not the voice, but only one pair was heard, so this is a lead and not a finding.
- The `leo` and `zac` clips were clear. This page does not record which decoder made them. Check before relying on it.
- Orpheus is still slower than real time (1.9 to 2.8 s per audio second warm), ignores `speed`, falls back to `tara` for bad voices, and cannot be cancelled. So Kokoro stays the easier first server.
- Chatterbox was not tried. Neither server failed the listening check badly enough to need it.

Still open, and not required to close #812:

- [ ] Re-make one `tara` clip with the CPU decoder and one with the CUDA decoder from the same text, and A/B them, to confirm the decoder is the cause.
- [ ] Repeat the outage test with `lms server stop` and `lms server start`, on a day LM Studio's settings are known.
- [ ] Confirm Orpheus's speed on a quiet machine with other GPU programs closed.
- [ ] Try the profile switch (URL, model, voice) once the speech source in #815 exists. That is tracked on #815.

## Criteria status

| Criterion | Status |
|---|---|
| Commit or version, model ID, quantization, driver, voice, endpoint for each server | Met (see Setup). Chatterbox not tried, with reasons |
| Table with all requested columns | Met |
| With LM Studio stopped, an uncached Orpheus phrase fails clearly. After restart it works | Partly met, by a substitute (dead port). The phrase did not fail clearly at HTTP level (HTTP 200, empty WAV). Restored phrase worked |
| Changing only the profile switches servers, with needed code changes written down | Written down. It cannot be tried until #815 exists |
| Mock and live results labeled apart | Met. All live. Two substitutes marked |
| Recommendation | Final: Kokoro by configuration alone. Orpheus by configuration plus the four handling points above, with a decoder question open |
| Listening for voice, intelligibility and quality | Done 2026-12-17. Two Orpheus CUDA-decoder clips muffled, the rest clear |
