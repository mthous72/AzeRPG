"""Tabulates a narration variety playtest (narration_variety_playtest_test.dart).

    python tool/playtest/narration_variety_report.py <raw.json> [<report.md>]

Counts are heuristics. The engine is told about phrases, first words,
gestures and spoken endings, so a fall in those shows it is obeyed;
"new wording" and "likeness" also count what it is never told about.
"""

import collections
import itertools
import json
import re
import statistics
import sys

ARMS = ["off", "npc", "variety", "both"]
GESTURES = re.compile(
    r"\b(?:eyes?|gazes?|glanc(?:e|es|ed|ing)|hands?|fingers?|thumbs?|knuckles?|palms?"
    r"|jaws?|quietly|silence|paus(?:e|es|ed)|breath(?:e|es|ed)?|sigh(?:s|ed)?"
    r"|shoulders?|shrugs?)\b"
)


def words(text):
    return re.findall(r"[^\W_]+(?:['’][^\W_]+)*", text.lower())


def grams(text, size=4):
    found = words(text)
    return {tuple(found[i : i + size]) for i in range(len(found) - size + 1)}


def likeness(texts):
    """Mean share of three-word runs two texts have in common, in percent."""
    sets = [grams(text, 3) for text in texts]
    pairs = [len(a & b) / max(1, min(len(a), len(b))) for a, b in itertools.combinations(sets, 2)]
    return 100 * statistics.mean(pairs) if pairs else 0


def first_sentence(text):
    return re.split(r"(?<=[.!?])[\"”]?\s", text.strip())[0]


def main():
    data = json.load(open(sys.argv[1], encoding="utf-8"))
    out = []
    say = out.append
    stories = data["stories"]
    say(f"# Narration variety playtest, {data['model']}\n")
    say(f"{data['date']}. Raw replies are in the JSON beside this file.\n")

    say("## One premise, opened many times\n")
    say("| Arm | Openings | Same first three words (most) | First sentence has wind, weather or a smell | Likeness of openings | Drawn |")
    say("|---|---|---|---|---|---|")
    samples = {}
    for arm in ARMS:
        turns = [s["turns"][0] for s in stories if s["arm"] == arm and s["part"] == "opening" and s["turns"]]
        texts = [t["narration"] for t in turns]
        starts = collections.Counter(" ".join(words(t)[:3]) for t in texts)
        sky = sum(bool(re.search(r"\b(?:wind|storm|rain|sky|smell\w*|reek\w*|stink\w*|fog|weather|tide)\b", first_sentence(t).lower())) for t in texts)
        top = starts.most_common(1)[0] if starts else ("", 0)
        say(f"| {arm} | {len(texts)} | {top[1]} (\"{top[0]}\") | {sky} | {likeness(texts):.1f}% | {sum(t['opening_drawn'] for t in turns)} |")
        samples[arm] = [first_sentence(t) for t in texts]

    say("\n## Whole stories (after the opening)\n")
    say("| Arm | Replies | Wording seen earlier in the story | Phrases in 3+ replies of a story | Gesture words per 100 | Most common first word | End on speech | Words a reply | NPC draws failed | Failed stories |")
    say("|---|---|---|---|---|---|---|---|---|---|")
    for arm in ARMS:
        runs = [s for s in stories if s["arm"] == arm and s["part"] == "run"]
        old = total = shared = count = gestures = spoken = 0
        length = []
        first = []
        failed = 0
        for run in runs:
            seen = set()
            per = collections.Counter()
            starts = collections.Counter()
            for i, turn in enumerate(run["turns"]):
                text = turn["narration"]
                here = grams(text)
                per.update(here)
                if i:
                    old += len(here & seen)
                    total += len(here)
                    count += 1
                    length.append(len(words(text)))
                    gestures += len(GESTURES.findall(text.lower()))
                    spoken += bool(re.search(r"[\"”]\s*$", text))
                    starts[words(text)[0]] += 1
                    failed += turn["npc_failed"]
                seen |= here
            shared += sum(n >= 3 for n in per.values())
            if starts:
                first.append(starts.most_common(1)[0][1] / sum(starts.values()))
        if not count:
            continue
        say(
            f"| {arm} | {count} | {100 * old / total:.1f}% | {shared} | {100 * gestures / sum(length):.2f} | "
            f"{100 * statistics.mean(first):.0f}% | {spoken} | {statistics.mean(length):.0f} | {failed} | "
            f"{sum(bool(r['failed']) for r in runs)} |"
        )

    say("\n## Wait and cost\n")
    say("| Arm | First words, opening (median) | First words, later turns (median) | Cost a later turn |")
    say("|---|---|---|---|")
    cost = 0
    for arm in ARMS:
        mine = [s for s in stories if s["arm"] == arm]
        cost += sum(t["cost"] for s in mine for t in s["turns"])
        opened = [s["turns"][0]["first_words_ms"] for s in mine if s["turns"]]
        later = [t for s in mine for t in s["turns"][1:]]
        if later:
            say(
                f"| {arm} | {statistics.median(opened) / 1000:.1f} s | "
                f"{statistics.median(t['first_words_ms'] for t in later) / 1000:.1f} s | "
                f"${statistics.mean(t['cost'] for t in later):.5f} |"
            )
    say(f"\nWhole playtest: ${cost:.2f}.")

    say("\n## First sentences\n")
    for arm in ARMS:
        say(f"**{arm}**\n")
        out.extend(f"- {line}" for line in samples[arm])
        say("")
    text = "\n".join(out).rstrip() + "\n"
    if len(sys.argv) > 2:
        open(sys.argv[2], "w", encoding="utf-8", newline="\n").write(text)
    print(text)


main()
