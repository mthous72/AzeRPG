"""Counts what the refrain playtest (#1241) wrote.

    python tool/playtest/refrain_report.py <raw.json> [<raw.json> ...]

For each file: how many replies say the player's words back, say the
player's full name aloud, and how many short refrains each story returns
to. The definitions follow `narration_variety.dart`. It prints counts only,
never the replies.
"""

import json
import re
import sys

PLAIN = set(
    "a an and are as at be been but by for from had has have he her him his "
    "in into is it its not of on one or out she that the their them then "
    "there they this to up was were what who with you your".split()
)
EVERYDAY = set(
    "about again all am back can could did do does down here how i if just "
    "like me more my no now off only over said say says should so still "
    "than though too us very we when where which why will would".split()
)
WORD = re.compile(r"[^\W_]+(?:['’][^\W\d_]+)*")
SPOKEN = re.compile(r'["“]([^"”]*)["”]')
ASIDE = re.compile(r"\*[^*]*\*|\(+[^()]*\)+")


def words(text):
    return [w.replace("’", "'") for w in WORD.findall(text.lower())]


def says_back(narration, action, known):
    theirs = {
        w for w in words(ASIDE.sub(" ", action)) if len(w) >= 4 and w not in known
    }
    if not theirs:
        return False
    shared = set()
    for line in SPOKEN.findall(narration):
        said = words(line)
        own = [w for w in said if w not in known]
        taken = [w for w in own if w in theirs]
        if taken and len(taken) == len(own) and len(said) <= 3:
            return True
        shared.update(taken)
    return len(shared) >= 3


def says_name(narration, name):
    return any(
        f" {name} " in f" {' '.join(words(line))} "
        for line in SPOKEN.findall(narration)
    )


def refrains(narrations, known):
    """Runs of two or three words, two of them telling, in 3+ replies."""
    seen = {}
    for text in narrations:
        said = words(text)
        here = set()
        for size in (2, 3):
            for i in range(len(said) - size + 1):
                run = said[i : i + size]
                telling = [w for w in run if w not in known and w not in EVERYDAY]
                if len(telling) >= 2:
                    here.add(" ".join(run))
        for run in here:
            seen[run] = seen.get(run, 0) + 1
    kept = []
    for run, count in sorted(seen.items(), key=lambda e: (-e[1], -len(e[0]), e[0])):
        if count < 3:
            break
        pairs = {" ".join(run.split()[i : i + 2]) for i in range(len(run.split()) - 1)}
        if any(pairs & other for _, _, other in kept):
            continue
        kept.append((run, count, pairs))
    return [(run, count) for run, count, _ in kept]


def report(path):
    data = json.load(open(path, encoding="utf-8"))
    stories = [s for s in data["stories"] if not s["failed"]]
    replies = echoes = named = noted = length = 0
    refrain_count = refrain_replies = worst = 0
    cost = 0.0
    for story in stories:
        known = set(PLAIN)
        for name in (story["player"], story["npc"], story["title"]):
            for w in words(name):
                known.update((w, w + "'s"))
        full = " ".join(words(story["player"]))
        turns = story["turns"][1:]  # The opening answers nothing.
        for turn in turns:
            replies += 1
            length += len(words(turn["narration"]))
            echoes += says_back(turn["narration"], turn["input"], known)
            named += says_name(turn["narration"], full)
            noted += turn["overused"] > 0
        cost += sum(t["cost"] for t in story["turns"])
        found = refrains([t["narration"] for t in story["turns"]], known)
        refrain_count += len(found)
        refrain_replies += sum(count for _, count in found)
        worst = max([worst] + [count for _, count in found])
    failed = len(data["stories"]) - len(stories)
    print(f"{data['label']}: {data['model']}, {len(stories)} stories, {failed} failed")
    print(f"  replies to a player line        {replies}")
    print(f"  say the player's words back     {echoes} ({echoes / replies:.0%})")
    print(f"  say the player's full name      {named} ({named / replies:.0%})")
    print(f"  refrains a story (3+ replies)   {refrain_count / len(stories):.1f}")
    print(f"  replies a refrain is in, mean   {refrain_replies / max(refrain_count, 1):.1f}")
    print(f"  most replies sharing a refrain  {worst}")
    print(f"  turns that were sent a note     {noted} ({noted / replies:.0%})")
    print(f"  words a reply                   {length / replies:.0f}")
    print(f"  cost                            ${cost:.3f}")


if __name__ == "__main__":
    for path in sys.argv[1:]:
        report(path)
