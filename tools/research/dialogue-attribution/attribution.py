"""Research code for issue #814: who speaks each quoted line.

Nothing here ships in the app. Offline: loader, quote extractor, scoring, the model-tag parser
and the prototype local matcher (method 2). The network runs are in run_models.py.

A "line" is a top-level quoted span, source range [start, end) including its quote marks.
A prediction is a campaign character id, or NARRATOR (the fallback).
"""

from __future__ import annotations

import difflib
import json
import re
from dataclasses import dataclass, field
from pathlib import Path

HERE = Path(__file__).parent
NARRATOR = "narrator"
OPEN_QUOTES = '"“'
CLOSE_QUOTES = '"”'


# ---------------------------------------------------------------- loading


@dataclass
class Scene:
    id: str
    title: str
    cast: list[str]
    text: str
    expected: list[str]  # speaker per quoted line, in order
    debatable: set[int] = field(default_factory=set)  # 0-based line indexes
    gen: str | None = None

    @property
    def speakers(self) -> int:
        return len({s for s in self.expected if s != NARRATOR})


def load_cast() -> dict:
    return json.loads((HERE / "cast.json").read_text(encoding="utf8"))


_marker = re.compile(r"<<([a-z_]+)>>")


def load_scenes() -> list[Scene]:
    raw = (HERE / "scenes.txt").read_text(encoding="utf8")
    scenes = []
    for block in re.split(r"^=== ", raw, flags=re.M)[1:]:
        head, body = block.split("\n---\n", 1)
        lines = head.strip().split("\n")
        meta = {"id": lines[0].strip()}
        for line in lines[1:]:
            key, value = line.split(":", 1)
            meta[key.strip()] = value.strip()
        body = body.strip("\n")
        expected, clean, last = [], [], 0
        for m in _marker.finditer(body):
            clean.append(body[last : m.start()])
            expected.append(m.group(1))
            last = m.end()
        clean.append(body[last:])
        text = "".join(clean)
        quotes = extract_quotes(text)
        if len(quotes) != len(expected):
            raise ValueError(f"{meta['id']}: {len(expected)} labels, {len(quotes)} quotes")
        for (start, _), _label in zip(quotes, expected):
            pass
        scenes.append(
            Scene(
                id=meta["id"],
                title=meta["title"],
                cast=meta["cast"].split(),
                text=text,
                expected=expected,
                debatable={int(n) - 1 for n in meta.get("debatable", "").split()},
                gen=meta.get("gen"),
            )
        )
    cast = load_cast()
    for s in scenes:
        for who in s.cast + s.expected:
            if who != NARRATOR and who not in cast:
                raise ValueError(f"{s.id}: unknown id {who}")
    return scenes


# ---------------------------------------------------------------- quotes


def extract_quotes(text: str) -> list[tuple[int, int]]:
    """Top-level double-quoted spans as (start, end), end exclusive, marks included. Single quotes
    inside are part of the span. An unclosed quote is ignored."""
    spans, start = [], None
    for i, ch in enumerate(text):
        if start is None:
            if ch in OPEN_QUOTES:
                start = i
        elif ch in CLOSE_QUOTES:
            spans.append((start, i + 1))
            start = None
    return spans


# ---------------------------------------------------------------- scoring


@dataclass
class Counts:
    correct: int = 0  # character id, right
    fallback_ok: int = 0  # narrator expected, narrator given
    wrong: int = 0  # a character id that is not the expected one (incl. a guess on a narrator line)
    unresolved: int = 0  # narrator given where a character was expected

    def add(self, other: "Counts") -> None:
        self.correct += other.correct
        self.fallback_ok += other.fallback_ok
        self.wrong += other.wrong
        self.unresolved += other.unresolved

    @property
    def total(self) -> int:
        return self.correct + self.fallback_ok + self.wrong + self.unresolved

    def row(self) -> str:
        return f"{self.correct} / {self.wrong} / {self.unresolved} (+{self.fallback_ok} fallback ok) of {self.total}"


def score(expected: list[str], predicted: list[str], skip: set[int] | None = None) -> Counts:
    c = Counts()
    for i, (e, p) in enumerate(zip(expected, predicted)):
        if skip and i in skip:
            continue
        if e == NARRATOR:
            if p == NARRATOR:
                c.fallback_ok += 1
            else:
                c.wrong += 1
        elif p == e:
            c.correct += 1
        elif p == NARRATOR:
            c.unresolved += 1
        else:
            c.wrong += 1
    return c


# ---------------------------------------------------------------- method 1: speaker tags

TAG = re.compile(r"\{\{([^{}\n]{1,40})\}\}")
VALID_ID = re.compile(r"^[a-z][a-z0-9_]*$|^\?$")


@dataclass
class TagParse:
    clean: str  # text with well-formed tags removed
    predicted: list[str]  # per quoted line of `clean`
    omitted: int  # quoted lines with no tag
    unknown_ids: list[str]  # tags whose id is not in the cast (and not ? / narrator)
    malformed: int  # stray tag-like fragments left after stripping


def parse_tags(raw: str, cast_ids: set[str], lenient: bool = False) -> TagParse:
    """Strip `{{id}}` tags. A tag applies to the quote that starts right after it (spaces and
    asterisks allowed between). `?` and unknown ids give NARRATOR. A quote with no tag is omitted
    and falls back to NARRATOR."""
    clean_parts, tag_at, last, pos = [], {}, 0, 0
    unknown = []
    for m in TAG.finditer(raw):
        clean_parts.append(raw[last : m.start()])
        pos += m.start() - last
        tag_at[pos] = m.group(1).strip()
        last = m.end()
    clean_parts.append(raw[last:])
    clean = "".join(clean_parts)
    quotes = extract_quotes(clean)
    predicted, omitted = [], 0
    used = set()
    inherit: dict[int, bool] = {}
    for qi, (start, _) in enumerate(quotes):
        # strict: the tag sits at `start`, or just before it across asterisks/spaces
        key = None
        for back in range(0, 4):
            k = start - back
            if k in tag_at and (back == 0 or set(clean[k:start]) <= {"*", " "}):
                key = k
                break
        if key is None and lenient:
            # lenient 1: a tag earlier in the same paragraph, after the previous quote began
            floor = quotes[qi - 1][0] if qi else -1
            near = [k for k in tag_at if floor < k <= start and k not in used and "\n\n" not in clean[k:start]]
            key = max(near) if near else None
        if key is None and lenient and qi and (qi - 1) in inherit:
            # lenient 2: the second half of a split speech inherits (comma, no full stop between)
            gap = clean[quotes[qi - 1][1] : start]
            if not re.search(r"[.!?]", gap) and "\n" not in gap:
                predicted.append(predicted[-1])
                inherit[qi] = True
                continue
        if key is None:
            predicted.append(NARRATOR)
            omitted += 1
            continue
        used.add(key)
        inherit[qi] = True
        who = tag_at[key]
        if who == "?" or who == NARRATOR:
            predicted.append(NARRATOR)
        elif who in cast_ids:
            predicted.append(who)
        else:
            unknown.append(who)
            predicted.append(NARRATOR)
    for k, who in tag_at.items():
        if k not in used and who not in ("?", NARRATOR) and who not in cast_ids:
            unknown.append(who)
    malformed = len(re.findall(r"\{\{|\}\}|\{[a-z_?]+\}|\[\[[a-z_?]+\]\]", clean))
    return TagParse(clean, predicted, omitted, unknown, malformed)


def ws(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def integrity(original: str, returned_clean: str) -> dict:
    """Prose integrity of a tag round trip: the visible text must equal the original (whitespace
    differences ignored). Reports words dropped and added when it does not."""
    a, b = ws(original), ws(returned_clean)
    if a == b:
        return {"ok": True, "dropped": 0, "added": 0}
    aw, bw = a.split(), b.split()
    dropped = added = 0
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, aw, bw, autojunk=False).get_opcodes():
        if op in ("delete", "replace"):
            dropped += i2 - i1
        if op in ("insert", "replace"):
            added += j2 - j1
    return {"ok": False, "dropped": dropped, "added": added}


# ---------------------------------------------------------------- method 2: local matcher

VERBS = (
    "said|says|asked|asks|replied|replies|answered|whispered|muttered|murmured|shouted|called|"
    "cried|yelled|snapped|growled|warned|added|continued|began|declared|insisted|hissed|"
    "told|demanded|offered|agreed|suggested|sighed|laughed|breathed|barked|spoke|responded"
)
_ADV = r"(?:\w+ly\s+)?"


def _names(cast: dict, ids: list[str]) -> dict[str, set[str]]:
    """Every name form -> the ids that answer to it: name, aliases, and each capitalised word of a
    name that is at least three letters (so "Lady Orsa" is also "Orsa"). A form shared by two
    characters is ambiguous; the matcher refuses to choose between them."""
    forms: dict[str, set[str]] = {}
    for cid in ids:
        info = cast[cid]
        cand = [info["name"], *info["aliases"]]
        cand += [w for w in info["name"].split() if len(w) >= 3 and w[0].isupper()]
        for form in cand:
            forms.setdefault(form.lower(), set()).add(cid)
    return forms


def match_lines(text: str, cast: dict, ids: list[str]) -> list[str]:
    forms = _names(cast, ids)
    alt = "|".join(re.escape(f) for f in sorted(forms, key=len, reverse=True))
    # markup asterisks are masked with spaces, so source ranges stay valid
    masked = text.replace("*", " ")
    quotes = extract_quotes(text)
    after_re = re.compile(
        rf"^[,.]?\s*(?:\b(?P<na>{alt})\s+{_ADV}(?:{VERBS})\b|(?:{VERBS})\s+(?P<nb>{alt})\b)",
        re.I,
    )
    before_re = re.compile(
        rf"\b(?P<nn>{alt})\s+{_ADV}(?:{VERBS})\b[^.!?\"\u201c\u201d]{{0,30}}[,:]?\s*$", re.I
    )
    out = []
    for qi, (start, end) in enumerate(quotes):
        prev_end = quotes[qi - 1][1] if qi else 0
        next_start = quotes[qi + 1][0] if qi + 1 < len(quotes) else len(masked)
        found = set()
        # attribution after the closing quote, before the next quote
        m = after_re.match(masked[end:next_start].split("\n")[0])
        if m:
            found.add((m.group("na") or m.group("nb")).lower())
        # attribution before the opening quote: the clause since the last sentence end or quote
        sentence = re.split(r"(?<=[.!?])\s+|\n", masked[prev_end:start])[-1]
        m2 = before_re.search(sentence)
        if m2:
            found.add(m2.group("nn").lower())
        who = None
        ids_found = set()
        for f in found:
            ids_found |= forms[f]
        if len(ids_found) == 1:
            who = next(iter(ids_found))
        out.append(who or NARRATOR)
    return out


def naive_nearest(text: str, cast: dict, ids: list[str]) -> list[str]:
    """Baseline, not a candidate: the cast name nearest the quote within 60 characters, either side,
    quote text excluded. This is the 'name is nearby' guess the issue calls an error."""
    forms = _names(cast, ids)
    alt = "|".join(re.escape(f) for f in sorted(forms, key=len, reverse=True))
    rx = re.compile(rf"\b({alt})\b", re.I)
    quotes = extract_quotes(text)
    out = []
    for qi, (start, end) in enumerate(quotes):
        best, dist = None, 10**9
        for m in rx.finditer(text):
            if start <= m.start() < end:
                continue
            d = start - m.end() if m.end() <= start else m.start() - end
            if d < dist and d <= 60:
                ids_ = forms[m.group(1).lower()]
                if len(ids_) == 1:
                    best, dist = next(iter(ids_)), d
        out.append(best or NARRATOR)
    return out
