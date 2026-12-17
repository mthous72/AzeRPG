"""Scores the raw runs (results/raw-*.jsonl) and the local matcher against the frozen labels.

    python score_results.py        # prints markdown tables, writes results/summary.json

Offline. Per method it reports correctly assigned, wrongly assigned and unresolved lines apart
(narrator fallbacks that were the right answer are a fourth column), prose integrity for the
tag method, call counts, tokens, cost and latency.
"""

from __future__ import annotations

import json
import re
import statistics
import time

import attribution as A

BUCKETS = [("0-1 speakers", lambda n: n <= 1), ("2", lambda n: n == 2), ("3-4", lambda n: 3 <= n <= 4), ("5-6", lambda n: n >= 5)]


def fence_strip(text: str) -> str:
    t = text.strip()
    m = re.match(r"^```[a-z]*\n(.*)\n```$", t, re.S)
    return m.group(1) if m else t


def norm(text: str) -> str:
    return " " + re.sub(r"\s+", " ", re.sub(r"[^a-z0-9' ]+", " ", text.lower())).strip() + " "


def label_parse(content: str, n: int, ids: set[str], lenient: bool = False) -> tuple[list[str], int, int]:
    """-> predictions per quote, unknown-id count, 1 if the reply was not usable JSON.
    Strict: the whole reply is one JSON object. Lenient: the last {...} object in the reply."""
    text = fence_strip(content)
    try:
        data = json.loads(text)
    except json.JSONDecodeError:
        data = None
        if lenient:
            objs = re.findall(r"\{[^{}]*\}", text)
            try:
                data = json.loads(objs[-1]) if objs else None
            except json.JSONDecodeError:
                data = None
    if not isinstance(data, dict):
        return [A.NARRATOR] * n, 0, 1
    out, unknown = [], 0
    for i in range(1, n + 1):
        v = data.get(str(i), data.get(f"Q{i}"))
        if isinstance(v, str) and v in ids:
            out.append(v)
        else:
            if isinstance(v, str) and v not in (A.NARRATOR, "?", "unknown", "none", ""):
                unknown += 1
            out.append(A.NARRATOR)
    return out, unknown, 0


class Tally:
    def __init__(self) -> None:
        self.c = A.Counts()
        self.cd = A.Counts()  # without the debatable lines
        self.by_bucket = {b: A.Counts() for b, _ in BUCKETS}
        self.calls = self.errors = 0
        self.tokens_in = self.tokens_out = 0
        self.cost = 0.0
        self.latency: list[float] = []
        self.integrity_fail = self.dropped_words = self.added_words = 0
        self.runs = 0
        self.omitted = self.unknown = self.malformed = self.unparseable = 0
        self.lines = 0
        self.unscored = 0
        self.dup_runs = self.drop_runs = self.extra_quotes = 0
        self.misses: dict[str, list[str]] = {}

    def add_scene(self, scene: A.Scene, pred: list[str]) -> None:
        self.c.add(A.score(scene.expected, pred))
        self.cd.add(A.score(scene.expected, pred, scene.debatable))
        for name, test in BUCKETS:
            if test(scene.speakers):
                self.by_bucket[name].add(A.score(scene.expected, pred))
        bad = [f"{i + 1}:{e}->{p}" for i, (e, p) in enumerate(zip(scene.expected, pred)) if e != p]
        if bad:
            self.misses.setdefault(scene.id, []).append(" ".join(bad))

    def usage(self, row: dict) -> None:
        self.calls += 1
        if "error" in row or not row.get("content"):
            self.errors += 1
        u = row.get("usage") or {}
        self.tokens_in += u.get("prompt_tokens", 0)
        self.tokens_out += u.get("completion_tokens", 0)
        self.cost += u.get("cost", 0) or 0
        self.latency.append(row.get("latency_s", 0))


def score_gen(scene: A.Scene, cast: dict, raw: str, t: Tally, lenient: bool = False) -> None:
    import run_models as R

    parse = A.parse_tags(fence_strip(raw), set(scene.cast), lenient)
    t.omitted += parse.omitted
    t.unknown += len(parse.unknown_ids)
    t.malformed += parse.malformed
    quotes = A.extract_quotes(parse.clean)
    qnorm = [norm(parse.clean[s + 1 : e - 1]) for s, e in quotes]
    whole = norm(parse.clean)
    pred, dropped, duped, used = [], 0, 0, set()
    for line in R.gen_lines(scene, cast):
        frag = norm(line["text"])
        hits = [i for i, q in enumerate(qnorm) if frag in q]
        if not hits:
            dropped += 1
            pred.append(None)
            continue
        if len(hits) > 1 or whole.count(frag) > 1:
            duped += 1
        used.add(hits[0])
        pred.append(parse.predicted[hits[0]])
    t.extra_quotes += len(quotes) - len(used)
    t.runs += 1
    t.drop_runs += dropped > 0
    t.dup_runs += duped > 0
    exp = list(scene.expected)
    # a dropped line has no prediction: counted unresolved (it was never assigned), flagged in drop_runs
    fixed = [A.NARRATOR if p is None else p for p in pred]
    t.c.add(A.score(exp, fixed))
    t.cd.add(A.score(exp, fixed, scene.debatable))
    for name, test in BUCKETS:
        if test(scene.speakers):
            t.by_bucket[name].add(A.score(exp, fixed))


def main() -> None:
    scenes = {s.id: s for s in A.load_scenes()}
    cast = A.load_cast()
    tallies: dict[str, Tally] = {}

    def tally(key: str) -> Tally:
        return tallies.setdefault(key, Tally())

    # deterministic methods
    for name, fn in (("local matcher", A.match_lines), ("naive nearest-name (baseline)", A.naive_nearest)):
        t = tally(name)
        t0 = time.perf_counter()
        for s in scenes.values():
            t.add_scene(s, fn(s.text, cast, s.cast))
        t.latency = [round((time.perf_counter() - t0) * 1000, 2)]
        t.calls = 0

    for path in sorted((A.HERE / "results").glob("raw-*.jsonl")):
        if path.stem.endswith("_ignore"):
            continue
        for line in path.read_text(encoding="utf8").splitlines():
            row = json.loads(line)
            scene = scenes[row["scene"]]
            variant = f" [{row['variant']}]" if row.get("variant") else ""
            key = f"{row['model']}{variant} / {row['cell']}"
            t = tally(key)
            t.usage(row)
            content = row.get("content") or ""
            if row["cell"] == "tagcopy":
                for lenient in (False, True):
                    tt = tally(key + " (lenient parse)") if lenient else t
                    parse = A.parse_tags(fence_strip(content), set(scene.cast), lenient)
                    tt.runs += 1
                    tt.omitted += parse.omitted if scene.expected else 0
                    tt.unknown += len(parse.unknown_ids)
                    tt.malformed += parse.malformed
                    integ = A.integrity(scene.text, parse.clean) if content else {"ok": False, "dropped": 99, "added": 0}
                    if not integ["ok"]:
                        tt.integrity_fail += 1
                        tt.dropped_words += integ["dropped"]
                        tt.added_words += integ["added"]
                    if len(parse.predicted) != len(scene.expected):
                        tt.unscored += len(scene.expected)
                    pred = parse.predicted if len(parse.predicted) == len(scene.expected) else [A.NARRATOR] * len(scene.expected)
                    tt.add_scene(scene, pred)
            elif row["cell"] == "taggen":
                score_gen(scene, cast, content, t)
                score_gen(scene, cast, content, tally(key + " (lenient parse)"), True)
            else:
                for lenient in (False, True):
                    tt = tally(key + " (last JSON object)") if lenient else t
                    pred, unk, bad = label_parse(content, len(scene.expected), set(scene.cast), lenient)
                    tt.runs += 1
                    tt.unknown += unk
                    tt.unparseable += bad
                    tt.add_scene(scene, pred)

    lines = ["| Method / cell | correct | wrong | unresolved | fallback ok | scored lines |", "|---|---|---|---|---|---|"]
    for k, t in tallies.items():
        lines.append(f"| {k} | {t.c.correct} | {t.c.wrong} | {t.c.unresolved} | {t.c.fallback_ok} | {t.c.total} |")
    print("\n".join(lines))
    print("\nWithout the debatable labels:")
    for k, t in tallies.items():
        print(f"- {k}: {t.cd.correct} / {t.cd.wrong} / {t.cd.unresolved} (+{t.cd.fallback_ok}) of {t.cd.total}")
    print("\nBy distinct speakers in the scene (correct / wrong / unresolved, +fallback ok):")
    print("| Method / cell | " + " | ".join(b for b, _ in BUCKETS) + " |")
    print("|---|" + "---|" * len(BUCKETS))
    for k, t in tallies.items():
        cells = []
        for b, _ in BUCKETS:
            x = t.by_bucket[b]
            cells.append(f"{x.correct}/{x.wrong}/{x.unresolved} (+{x.fallback_ok})")
        print(f"| {k} | " + " | ".join(cells) + " |")
    print("\nTag and call health:")
    print("| Cell | calls | errors | runs | prose changed | words dropped/added | lines dropped (runs) | dup (runs) | extra quotes | omitted tags | unknown ids | malformed | bad JSON | tokens in/out | cost USD | latency p50 / max s |")
    print("|---|" + "---|" * 15)
    for k, t in tallies.items():
        if not t.calls:
            continue
        lat = t.latency
        print(
            f"| {k} | {t.calls} | {t.errors} | {t.runs} | {t.integrity_fail} | {t.dropped_words}/{t.added_words} | "
            f"{t.drop_runs} | {t.dup_runs} | {t.extra_quotes} | {t.omitted} | {t.unknown} | {t.malformed} | {t.unparseable} | "
            f"{t.tokens_in}/{t.tokens_out} | {t.cost:.4f} | {statistics.median(lat):.1f} / {max(lat):.1f} |"
        )
    total = sum(t.cost for t in tallies.values())
    print(f"\nTotal cost USD: {total:.4f}")
    print("\nWhere runs missed (scene: line:expected->got, per run):")
    for k, t in tallies.items():
        if t.misses:
            print(f"- {k}")
            for sid, m in sorted(t.misses.items()):
                print(f"  - {sid}: {' | '.join(m)}")
    (A.HERE / "results" / "summary.json").write_text(
        json.dumps(
            {k: {"correct": t.c.correct, "wrong": t.c.wrong, "unresolved": t.c.unresolved, "fallback_ok": t.c.fallback_ok,
                 "calls": t.calls, "cost": t.cost} for k, t in tallies.items()},
            indent=1,
        ),
        encoding="utf8",
    )


if __name__ == "__main__":
    main()
