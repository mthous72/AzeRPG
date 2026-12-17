"""Network runs for issue #814 (NOT part of the quality gate; needs the OpenRouter playtest key).

    python -I run_models.py [--runs 3] [--models id,id] [--dry]

Reads the key from ~/.azerpg-playtest-key inside this process only; it is never printed, logged or
written. Raw replies go to results/raw-<model>.jsonl for scoring by score_results.py.

Cells per model (the labeled set is frozen, see FROZEN.sha256):
  tagcopy  method 1: the story model gets the scene prose and returns it with {{id}} tags
  taggen   method 1: the story model writes the prose from the scripted lines, with tags
  label    method 3: a second call gets the passage with numbered quotes, returns JSON speakers
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import attribution as A

MODELS = [
    "anthropic/claude-haiku-5.5",
    "google/gemma-4-26b-a4b-it",
    "qwen/qwen4-35b-a3b",
]
URL = "https://openrouter.ai/api/v1/chat/completions"
OUT = A.HERE / "results"


def cast_block(cast: dict, ids: list[str]) -> str:
    lines = []
    for cid in ids:
        info = cast[cid]
        also = f" (also called: {', '.join(info['aliases'])})" if info["aliases"] else ""
        role = " [player character]" if info.get("player") else ""
        lines.append(f"- {cid}: {info['name']}{also}{role}")
    return "\n".join(lines)


TAG_RULES = (
    "Speaker tags: put a tag {{id}} immediately before the opening quote mark of every quoted line "
    "of spoken dialogue, where id is the speaker's id from the cast list below. Use {{?}} when the "
    "speaker is not in the cast, cannot be told from the text, or the quote is not spoken aloud "
    "(a thought, a sign, a title). The tags are hidden from the player. Tag quoted lines only, "
    "never narration."
)


def prompt_tagcopy(scene: A.Scene, cast: dict) -> list[dict]:
    system = (
        "You are the narrator of a fantasy roleplaying story, in third person and past tense.\n"
        f"{TAG_RULES}\n\nCast:\n{cast_block(cast, scene.cast)}"
    )
    user = (
        "Reproduce the passage below exactly, character for character, adding only the speaker "
        "tags. Output the passage only, with no commentary.\n\nPASSAGE:\n<<<\n"
        f"{scene.text}\n>>>"
    )
    return [{"role": "system", "content": system}, {"role": "user", "content": user}]


def gen_lines(scene: A.Scene, cast: dict) -> list[dict]:
    quotes = A.extract_quotes(scene.text)
    lines = []
    for (start, end), who in zip(quotes, scene.expected):
        text = scene.text[start + 1 : end - 1].strip().rstrip(",")
        name = cast[who]["name"] if who != A.NARRATOR else "an unseen voice (not a cast member)"
        lines.append({"who": who, "name": name, "text": text})
    return lines


def prompt_taggen(scene: A.Scene, cast: dict) -> list[dict]:
    system = (
        "You are the narrator of a fantasy roleplaying story, in third person and past tense. Use "
        "straight double quotes for speech and asterisks for an action or thought where natural.\n"
        f"{TAG_RULES}\n\nCast:\n{cast_block(cast, scene.cast)}"
    )
    items = "\n".join(
        f'{i}. {l["name"]}: "{l["text"]}"' for i, l in enumerate(gen_lines(scene, cast), 1)
    )
    user = (
        f"Setting: {scene.gen}\n\nWrite a short passage of 60 to 140 words in which these lines are "
        "spoken, in this order. Each line appears exactly as given, inside quotes, spoken only by "
        "the named speaker; you may split a line around an attribution. Add the speaker tags.\n\n"
        f"{items}"
    )
    return [{"role": "system", "content": system}, {"role": "user", "content": user}]


def numbered(scene: A.Scene) -> str:
    out, last = [], 0
    for n, (start, _) in enumerate(A.extract_quotes(scene.text), 1):
        out.append(scene.text[last:start] + f"[Q{n}]")
        last = start
    out.append(scene.text[last:])
    return "".join(out)


def prompt_label(scene: A.Scene, cast: dict) -> list[dict]:
    system = (
        "You label who speaks each quoted line of a story passage. Each quoted line is numbered "
        "[Q1], [Q2], ... just before it. Reply with only a JSON object that maps each number to a "
        'cast id, for example {"1": "mara", "2": "narrator"}. Use "narrator" when the speaker is '
        "not in the cast, cannot be told from the text, or the quote is not spoken aloud (a "
        "thought, a sign, a title). Do not guess.\n\nCast:\n" + cast_block(cast, scene.cast)
    )
    return [
        {"role": "system", "content": system},
        {"role": "user", "content": "PASSAGE:\n<<<\n" + numbered(scene) + "\n>>>"},
    ]


def call(key: str, model: str, messages: list[dict], max_tokens: int, temperature: float, reasoning: bool = True, reasoning_off: bool = False) -> dict:
    body = {
        "model": model,
        "messages": messages,
        "max_tokens": max_tokens,
        "temperature": temperature,
        "usage": {"include": True},
    }
    if reasoning_off:
        body["reasoning"] = {"enabled": False}
    elif reasoning:
        body["reasoning"] = {"effort": "minimal"}
    result: dict = {}
    for attempt in range(4):
        started = time.perf_counter()
        req = urllib.request.Request(
            URL,
            data=json.dumps(body).encode(),
            headers={"Authorization": f"Bearer {key}", "Content-Type": "application/json"},
        )
        try:
            with urllib.request.urlopen(req, timeout=120) as resp:
                data = json.loads(resp.read())
            result = {
                "content": (data.get("choices") or [{}])[0].get("message", {}).get("content") or "",
                "finish": (data.get("choices") or [{}])[0].get("finish_reason"),
                "usage": data.get("usage"),
                "latency_s": round(time.perf_counter() - started, 3),
                "attempts": attempt + 1,
            }
            return result
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf8", "replace")[:300]
            result = {"error": f"HTTP {e.code}: {detail}", "latency_s": round(time.perf_counter() - started, 3)}
            if e.code == 400 and "reasoning" in body:
                del body["reasoning"]  # the model refuses the field: retry without it
                result["reasoning_dropped"] = True
                continue
            if e.code in (429, 500, 502, 503, 504):
                time.sleep(2 * (attempt + 1))
                continue
            return result
        except Exception as e:  # noqa: BLE001 - network noise, recorded
            result = {"error": f"{type(e).__name__}: {e}", "latency_s": round(time.perf_counter() - started, 3)}
            time.sleep(2)
    return result


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--models", default=",".join(MODELS))
    ap.add_argument("--max-scale", type=int, default=1, help="multiply every max_tokens (variant 'max<N>x')")
    ap.add_argument("--no-reasoning", action="store_true", help="omit the reasoning field (variant 'noreasoning')")
    ap.add_argument("--reasoning-off", action="store_true", help='send reasoning {"enabled": false} (variant "reasoningoff")')
    ap.add_argument("--dry", action="store_true", help="count calls, send nothing")
    args = ap.parse_args()

    scenes, cast = A.load_scenes(), A.load_cast()
    jobs = []
    for scene in scenes:
        for r in range(args.runs):
            jobs.append(("tagcopy", scene, r, prompt_tagcopy(scene, cast), 1500, 0.7))
            if scene.expected:
                jobs.append(("label", scene, r, prompt_label(scene, cast), 800, 0.0))
            if scene.gen:
                jobs.append(("taggen", scene, r, prompt_taggen(scene, cast), 1500, 0.7))
    models = args.models.split(",")
    print(f"{len(jobs)} calls per model, {len(models) * len(jobs)} in all")
    if args.dry:
        return 0

    variant = "".join([f"max{args.max_scale}x" if args.max_scale != 1 else "", "noreasoning" if args.no_reasoning else "", "reasoningoff" if args.reasoning_off else ""])
    key = (Path.home() / ".azerpg-playtest-key").read_text().strip()
    OUT.mkdir(exist_ok=True)
    frozen = hashlib.sha256((A.HERE / "scenes.txt").read_bytes()).hexdigest()
    for model in models:
        def run(job):
            cell, scene, r, messages, max_tokens, temp = job
            res = call(key, model, messages, max_tokens * args.max_scale, temp, not args.no_reasoning, args.reasoning_off)
            return {
                "model": model, "cell": cell, "scene": scene.id, "run": r,
                "variant": variant, "max_tokens": max_tokens * args.max_scale, "temperature": temp, "scenes_sha256": frozen, **res,
            }

        started = time.time()
        with ThreadPoolExecutor(max_workers=6) as pool:
            rows = list(pool.map(run, jobs))
        path = OUT / f"raw-{model.replace('/', '__')}{'@' + variant if variant else ''}.jsonl"
        with path.open("w", encoding="utf8") as f:
            for row in rows:
                f.write(json.dumps(row, ensure_ascii=False) + "\n")
        errs = sum(1 for r in rows if "error" in r)
        print(f"{model}: {len(rows)} calls, {errs} errors, {time.time() - started:.0f}s -> {path.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
