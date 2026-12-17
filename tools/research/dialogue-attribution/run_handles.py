"""Real-prompt run for issue #895 (NOT part of the quality gate; needs the OpenRouter playtest key).

    python run_handles.py [--runs 2] [--npcs 1,2,4,6] [--models id,id] [--dry]
    python run_handles.py --score

Like run_models.py's `taggen` cell, but with the app's real prompt text and short handles:

- The rule is read from client/lib/engine/src/speaker_tags.dart (`speakerTagContract`), so the
  run tests what ships. The speaker list is the app's format ("- c1: Mara"), numbered in
  cast order (the player character is not listed, as in the app).
- Each scene is run with 1, 2, 4 and 6 NPCs on the list: the scene's own NPCs first, then
  decoys from cast.json, so the model chooses among more handles.
- The reply is parsed with the research parser in lenient mode (the app's two binding rules),
  handles mapped back to cast ids for scoring, and the tag-free prose is checked for the given
  lines being kept in order, chatter, and length (60 to 140 words asked).

The key is read from ~/.azerpg-playtest-key inside this process only; it is never printed,
logged or written. Raw replies: results/handles-<model>.jsonl.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import attribution as A
import run_models as R

DART = A.HERE.parents[2] / "client" / "lib" / "engine" / "src" / "speaker_tags.dart"
OUT = A.HERE / "results"
CHATTER = re.compile(r"\b(note:|i need to|wait,|as an ai|speaker tag|tags? (is|are)|here is|here's the)", re.I)


def contract() -> str:
    """`speakerTagContract` from the Dart source: adjacent string literals, unescaped."""
    src = DART.read_text(encoding="utf8")
    block = src.split("const speakerTagContract =", 1)[1].split(";", 1)[0]
    parts = re.findall(r"'((?:[^'\\]|\\.)*)'", block)
    return "".join(p.replace("\\'", "'") for p in parts)


def listed(scene: A.Scene, cast: dict, npcs: int) -> list[str]:
    """Cast ids on the speaker list: the scene's NPCs (not the player), then decoys."""
    own = [c for c in scene.cast if not cast[c].get("player")]
    decoys = [c for c in cast if c not in own and not cast[c].get("player")]
    return (own + decoys)[: max(npcs, len(own))]


def handles(ids: list[str]) -> dict[str, str]:
    return {f"c{i}": cid for i, cid in enumerate(ids, 1)}


def build(scene: A.Scene, cast: dict, npcs: int):
    ids = listed(scene, cast, npcs)
    by_handle = handles(ids)
    to_handle = {cid: h for h, cid in by_handle.items()}
    speaker_list = "Speaker list (handle: character):\n" + "\n".join(
        f"- {h}: {cast[cid]['name']}" for h, cid in by_handle.items()
    )
    system = (
        "You are the narrator of a fantasy roleplaying story, in third person and past tense. Use "
        "straight double quotes for speech and asterisks for an action or thought where natural.\n\n"
        f"{contract()}\n\n[this turn]\n{speaker_list}"
    )
    lines = R.gen_lines(scene, cast)
    items = "\n".join(f'{i}. {l["name"]}: "{l["text"]}"' for i, l in enumerate(lines, 1))
    user = (
        f"Setting: {scene.gen}\n\nWrite a short passage of 60 to 140 words in which these lines are "
        "spoken, in this order. Each line appears exactly as given, inside quotes, spoken only by "
        "the named speaker; you may split a line around an attribution.\n\n" + items
    )
    return by_handle, to_handle, lines, [{"role": "system", "content": system}, {"role": "user", "content": user}]


def judge(scene: A.Scene, by_handle: dict, lines: list[dict], content: str) -> dict:
    parsed = A.parse_tags(content, set(by_handle), lenient=True)
    predicted = [by_handle.get(p, A.NARRATOR) if p != A.NARRATOR else A.NARRATOR for p in parsed.predicted]
    # A reply with more or fewer quoted lines than were given cannot be lined up with the labels:
    # it is counted apart, not as wrong lines.
    aligned = len(predicted) == len(scene.expected)
    counts = A.score(scene.expected, predicted, scene.debatable) if aligned else A.Counts()
    clean, at, kept = parsed.clean, 0, True
    for line in lines:
        i = clean.find(line["text"].rstrip(".,!?"), at)
        if i < 0:
            kept = False
            break
        at = i + len(line["text"])
    words = len(re.findall(r"\w+", clean))
    return {
        "correct": counts.correct, "wrong": counts.wrong, "unresolved": counts.unresolved,
        "fallback_ok": counts.fallback_ok, "omitted": parsed.omitted,
        "unknown": len(parsed.unknown_ids), "malformed": parsed.malformed,
        "lines_kept": kept, "chatter": bool(CHATTER.search(clean)), "words": words,
        "padded": words > 160, "misaligned": not aligned,
    }


def score_file(path: Path) -> None:
    rows = [json.loads(l) for l in path.read_text(encoding="utf8").splitlines()]
    by_n: dict[int, list[dict]] = {}
    for r in rows:
        if "judged" in r:
            by_n.setdefault(r["npcs"], []).append(r["judged"])
    print(path.stem)
    for n in sorted(by_n):
        js = by_n[n]
        total = lambda k: sum(j[k] for j in js)  # noqa: E731
        print(
            f"  {n} NPCs: {len(js)} runs  correct {total('correct')} wrong {total('wrong')} "
            f"unresolved {total('unresolved')} (+{total('fallback_ok')} fallback ok)  "
            f"omitted {total('omitted')} malformed {total('malformed')} unknown {total('unknown')}  "
            f"prose changed {sum(not j['lines_kept'] for j in js)} chatter {sum(j['chatter'] for j in js)} "
            f"padded {sum(j['padded'] for j in js)} misaligned {sum(j['misaligned'] for j in js)}"
        )
    errs = sum(1 for r in rows if "error" in r)
    if errs:
        print(f"  {errs} calls failed")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=2)
    ap.add_argument("--npcs", default="1,2,4,6")
    ap.add_argument("--models", default=",".join(R.MODELS))
    ap.add_argument("--dry", action="store_true")
    ap.add_argument("--score", action="store_true", help="print the tables of the saved results")
    args = ap.parse_args()

    if args.score:
        for path in sorted(OUT.glob("handles-*.jsonl")):
            score_file(path)
        return 0

    scenes = [s for s in A.load_scenes() if s.gen]
    cast = A.load_cast()
    jobs = []
    for scene in scenes:
        for n in (int(x) for x in args.npcs.split(",")):
            if len([c for c in scene.cast if not cast[c].get("player")]) > n:
                continue  # the scene has more NPCs than the list allows
            for r in range(args.runs):
                jobs.append((scene, n, r))
    models = args.models.split(",")
    print(f"{len(jobs)} calls per model, {len(models) * len(jobs)} in all")
    if args.dry:
        return 0

    key = (Path.home() / ".azerpg-playtest-key").read_text().strip()
    OUT.mkdir(exist_ok=True)
    for model in models:
        def run(job):
            scene, n, r = job
            by_handle, _, lines, messages = build(scene, cast, n)
            # Gemma4 26B ignores reasoning effort and runs out of tokens (#814): switch it off.
            res = R.call(key, model, messages, 1500, 0.7, reasoning=False, reasoning_off=True)
            row = {"model": model, "scene": scene.id, "npcs": n, "run": r, **res}
            if res.get("content"):
                row["judged"] = judge(scene, by_handle, lines, res["content"])
            return row

        started = time.time()
        with ThreadPoolExecutor(max_workers=6) as pool:
            rows = list(pool.map(run, jobs))
        path = OUT / f"handles-{model.replace('/', '__')}.jsonl"
        with path.open("w", encoding="utf8") as f:
            for row in rows:
                f.write(json.dumps(row, ensure_ascii=False) + "\n")
        print(f"{model}: {len(rows)} calls, {sum('error' in r for r in rows)} errors, {time.time() - started:.0f}s")
        score_file(path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
