"""Build AzeRPG's bundled monster list for story encounters and passive Perception.

Keeps only a name, size, type, challenge rating, armor class, hit points, saving throw bonuses, initiative bonus,
passive Perception, the
attacks of one turn, damage resistances, immunities and vulnerabilities, the recharging attack that takes a saving throw
and terrains for each creature: no other statistics and no text. The attacks are
those of its Multiattack, or else the one that does the most damage on average, each as its name,
bonus and damage. Where a Multiattack leaves a choice, the hardest is taken. The saves are in the order strength,
dexterity, constitution, intelligence, wisdom, charisma. The creatures are the SRD 5.2.1's, from the Open5e API (document
srd-2024). That document has no terrains, so they are taken from the creature of the same name in
Open5e's srd-2014 document (SRD 5.1); RENAMED lists the ones the 2024 rules renamed. Open5e lists
both documents as CC-BY-4.0. A creature with no terrain is left out, and so is one that is no
threat (challenge rating 0) or is a celestial.

Usage, from the repository root (needs the network; standard library only):

  python tools/srd/convert_monsters.py --out client/assets/srd/monsters.json
"""

import argparse
import json
import re
import urllib.request
from pathlib import Path

URL = "https://api.open5e.com/v2/creatures/?document__key__in={}&limit=500&format=json"

# The app's terrains (sceneTerrains in scene_danger.dart), from Open5e's environments. Planes and
# other environments are left out.
TERRAINS = {
    "arctic": "arctic", "coast": "coast", "desert": "desert", "forest": "forest",
    "grassland": "grassland", "hills": "hills", "mountain": "mountain", "swamp": "swamp",
    "ruins": "ruins", "temple": "ruins", "tomb": "ruins",
    "caves": "underground", "underworld": "underground",
    "urban": "urban", "sewer": "urban", "ocean": "water", "lake": "water",
}

# SRD 5.2.1 name: SRD 5.1 name.
RENAMED = {
    "Bugbear Warrior": "Bugbear", "Centaur Trooper": "Centaur", "Cultist Fanatic": "Cult Fanatic",
    "Giant Venomous Snake": "Giant Poisonous Snake", "Gnoll Warrior": "Gnoll",
    "Goblin Warrior": "Goblin", "Goblin Boss": "Goblin", "Hobgoblin Warrior": "Hobgoblin",
    "Hobgoblin Captain": "Hobgoblin", "Kobold Warrior": "Kobold",
    "Merfolk Skirmisher": "Merfolk", "Sahuagin Warrior": "Sahuagin",
    "Swarm of Venomous Snakes": "Swarm of Poisonous Snakes", "Tough": "Thug",
    "Venomous Snake": "Poisonous Snake", "Warrior Veteran": "Veteran",
}


def fetch(document):
    request = urllib.request.Request(URL.format(document), headers={"User-Agent": "azerpg-srd-converter"})
    with urllib.request.urlopen(request, timeout=120) as response:
        data = json.load(response)
    if data["next"] or len(data["results"]) != data["count"]:
        raise SystemExit(f"{document}: the reply is not the whole list")
    return data["results"]


TEXT_ATTACK = re.compile(
    r"Attack Roll: \+(\d+).*?(\d+d\d+(?: \+ \d+)?)\)? (\w+) damage", re.DOTALL
)
# Damage a hit always adds, such as "plus 4 (1d8) Acid damage". One that needs something first is
# written ", plus" and is not read.
EXTRA_DAMAGE = re.compile(r" damage plus (\d+)(?: \((\d+d\d+(?: [+-] \d+)?)\))? (\w+) damage")
FIRST_DAMAGE = re.compile(r"(\d+)(?: \((\d+d\d+(?: [+-] \d+)?)\))? (\w+) damage")
SAVES = ("strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma")
NUMBERS = {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6}
# A part of a Multiattack, such as "two Claw attacks", "one Claw or Nightmare Ray attack" or
# "three attacks, using Rend or Tail Spike in any combination".
NAME = r"[A-Z][a-z]+(?: [A-Z][a-z]+)*"
NAMES = rf"{NAME}(?:(?:, or |, and |, | or | and ){NAME})*"
PART = re.compile(
    rf"\b({'|'.join(NUMBERS)}) (?:(?:other )?attacks, using ({NAMES}) in any combination"
    rf"|({NAMES}) attacks?)"
)
# A hydra's heads, when the fight starts.
HYDRA_HEADS = 5


# The source leaves out every vulnerability and many resistances to bludgeoning, piercing and
# slashing. These are the whole lists it has wrong, from the SRD 5.2.1's stat blocks (each checked
# against the official PDF on 2026-12-27). A Rakshasa's vulnerability needs a Bless spell, so it is
# left out.
_BPS = ["bludgeoning", "piercing", "slashing"]
_UNDEAD = ["acid", "bludgeoning", "cold", "fire", "lightning", "piercing", "slashing", "thunder"]
CORRECTED = {
    "Air Elemental": {"resist": ["bludgeoning", "lightning", "piercing", "slashing"]},
    "Awakened Tree": {"resist": ["bludgeoning", "piercing"], "vulnerable": ["fire"]},
    "Black Pudding": {"immune": ["acid", "cold", "lightning", "slashing"]},
    "Clay Golem": {"resist": _BPS},
    "Dust Mephit": {"vulnerable": ["fire"]},
    "Earth Elemental": {"vulnerable": ["thunder"]},
    "Ghost": {"resist": _UNDEAD},
    "Ice Mephit": {"vulnerable": ["fire"]},
    "Invisible Stalker": {"resist": _BPS},
    "Magma Mephit": {"vulnerable": ["cold"]},
    "Minotaur Skeleton": {"vulnerable": ["bludgeoning"]},
    "Mummy": {"vulnerable": ["fire"]},
    "Mummy Lord": {"vulnerable": ["fire"]},
    "Ochre Jelly": {"immune": ["lightning", "slashing"]},
    "Salamander": {"vulnerable": ["cold"]},
    "Shadow": {"vulnerable": ["radiant"]},
    "Skeleton": {"vulnerable": ["bludgeoning"]},
    "Specter": {"resist": _UNDEAD},
    "Swarm of Bats": {"resist": _BPS},
    "Swarm of Insects": {"resist": _BPS},
    "Swarm of Rats": {"resist": _BPS},
    "Swarm of Ravens": {"resist": _BPS},
    "Swarm of Venomous Snakes": {"resist": _BPS},
    "Tarrasque": {"resist": _BPS},
    "Treant": {"resist": ["bludgeoning", "piercing"], "vulnerable": ["fire"]},
    "Warhorse Skeleton": {"vulnerable": ["bludgeoning"]},
    "Will-o'-Wisp": {"resist": ["acid", "bludgeoning", "cold", "fire", "necrotic", "piercing", "slashing"]},
    "Wraith": {"resist": ["acid", "bludgeoning", "cold", "fire", "piercing", "slashing"]},
}
DEFENSES = {
    "resist": "damage_resistances",
    "immune": "damage_immunities",
    "vulnerable": "damage_vulnerabilities",
}


def defenses(creature):
    """The damage types the creature resists, ignores and takes double, without the empty lists."""
    listed = creature["resistances_and_immunities"]
    found = {
        key: sorted(entry["key"] for entry in listed[field]) for key, field in DEFENSES.items()
    }
    found.update(CORRECTED.get(creature["name"], {}))
    return {key: types for key, types in found.items() if types}


def average(damage):
    """The average of dice such as '2d6+3', or of a flat number."""
    found = re.fullmatch(r"(\d+)d(\d+)([+-]\d+)?", damage)
    if not found:
        return int(damage)
    count, die, bonus = found.groups()
    return int(count) * (int(die) + 1) / 2 + int(bonus or 0)


def written(name, to_hit, damage, kind, desc):
    """An attack as its text, such as 'Rend +11, 2d6+6 slashing plus 1d8 acid', and its average."""
    # The text says what a hit does; the list has a flat damage wrong (Flying Snake).
    first = FIRST_DAMAGE.search(desc)
    if first:
        flat, dice, first_kind = first.groups()
        damage, kind = (dice or flat).replace(" ", ""), first_kind.lower()
    text = f"{name.strip()} {to_hit:+d}, {damage} {kind}".strip()
    most = average(damage)
    extra = EXTRA_DAMAGE.search(desc)
    if extra:
        flat, dice, extra_kind = extra.groups()
        more = (dice or flat).replace(" ", "")
        text += f" plus {more} {extra_kind.lower()}"
        most += average(more)
    return text, most


def attack_of(action):
    """The action's attack as (text, average damage), or None when it is no attack."""
    best = None
    for hit in action.get("attacks") or []:
        count, die = hit["damage_die_count"], hit["damage_die_type"]
        if not count or not die or hit["to_hit_mod"] is None:
            continue
        bonus = hit["damage_bonus"] or 0
        kind = (hit.get("damage_type") or {}).get("key", "")
        damage = f"{count}{die.lower()}" + (f"{bonus:+d}" if bonus else "")
        found = written(action["name"], hit["to_hit_mod"], damage, kind, action["desc"])
        if not best or found[1] > best[1]:
            best = found
    if best:
        return best
    # A few creatures have an attack only in its text.
    found = TEXT_ATTACK.search(action["desc"])
    if not found:
        return None
    to_hit, damage, kind = found.groups()
    return written(action["name"], int(to_hit), damage.replace(" ", ""), kind.lower(), action["desc"])


def multiattack(name, text, attacks):
    """The attacks of the Multiattack [text], as (text, count, average), from [attacks] by name."""
    sentence = text.split(".")[0]
    if "as many Bite attacks as it has heads" in sentence:
        sentence = sentence.replace("as many Bite attacks as it has heads", "five Bite attacks")
    choices = []
    # ", or it makes" starts another way to attack; one that needs something first is left out.
    for way in sentence.split(", or it makes "):
        if " if it " in way:
            way = way.split(", or it makes ")[0].split(" if it ")[0]
            if choices:
                continue
        if choices:
            way = "makes " + way
        parts = []
        for number, using, named in PART.findall(way):
            known = [attacks[n] for n in re.split(r", or |, and |, | or | and ", using or named) if n in attacks]
            if known:
                best = max(known, key=lambda one: one[1])
                parts.append((best[0], NUMBERS[number], best[1]))
        if parts:
            choices.append(parts)
    if not choices:
        return None
    return max(choices, key=lambda parts: sum(count * most for _, count, most in parts))


def attack(creature):
    """What the creature attacks with in one turn: its Multiattack, or else its hardest attack.

    Such as '2x Rend +6, 2d6+4 slashing', 'Bite +5, 1d8+3 piercing; Claw +5, 1d4+3 slashing', or None.
    """
    actions = [a for a in creature["actions"] if a.get("action_type", "ACTION") == "ACTION"]
    attacks = {}
    for action in actions:
        found = attack_of(action)
        if found:
            attacks[action["name"].strip()] = found
    for action in actions:
        if action["name"] == "Multiattack":
            parts = multiattack(creature["name"], action["desc"], attacks)
            if parts:
                return "; ".join(
                    (f"{count}x " if count > 1 else "") + text for text, count, _ in parts
                )
            print(f"Multiattack not read: {creature['name']}: {action['desc']}")
    return max(attacks.values(), key=lambda one: one[1])[0] if attacks else None


def recharging(creature):
    """The attack that takes a saving throw, does damage and recharges, such as a breath weapon, or
    None. One that only adds an effect, such as a web, is left out."""
    for action in creature["actions"]:
        limits = action.get("usage_limits") or {}
        if action.get("action_type") != "ACTION" or limits.get("type") != "RECHARGE_ON_ROLL":
            continue
        desc = action["desc"]
        save = re.match(r"(\w+) Saving Throw: DC (\d+)", desc)
        damage = re.search(r"Failure:[^.]*?\((\d+d\d+(?: [+-] \d+)?)\) (\w+) damage", desc)
        if not save or not damage:
            continue
        found = {
            "name": action["name"].strip(),
            "save": save[1].lower(),
            "dc": int(save[2]),
            "damage": damage[1].replace(" ", ""),
            "type": damage[2].lower(),
            "recharge": limits["param"],
        }
        if "Success: Half damage" in desc:
            found["half"] = True
        # Everyone in a cone or line, and not one creature.
        if re.search(r"each (creature|enemy)", desc.split("Failure:")[0]):
            found["area"] = True
        return found
    return None


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, required=True)
    out = parser.parse_args().out
    terrains = {
        creature["name"].lower(): sorted(
            {TERRAINS[e["key"]] for e in creature["environments"] if e["key"] in TERRAINS}
        )
        for creature in fetch("srd-2014")
    }
    monsters, left_out = [], []
    for creature in sorted(fetch("srd-2024"), key=lambda c: c["name"]):
        name = creature["name"]
        rating = float(creature["challenge_rating"])
        kind = creature["type"]["key"]
        if rating <= 0 or kind == "celestial":
            continue
        found = terrains.get(RENAMED.get(name, name).lower())
        if not found:
            left_out.append(name)
            continue
        monster = {
            "name": name, "size": creature["size"]["key"], "type": kind, "cr": rating,
            "ac": creature["armor_class"], "hp": creature["hit_points"],
            "saves": [creature["saving_throws_all"][a] for a in SAVES], "terrains": found,
        }
        if creature["passive_perception"]:
            monster["perception"] = creature["passive_perception"]
        if creature["initiative_bonus"]:
            monster["initiative"] = creature["initiative_bonus"]
        monster.update(defenses(creature))
        hit = attack(creature)
        if hit:
            monster["attack"] = hit
        special = recharging(creature)
        if special:
            monster["special"] = special
        monsters.append(monster)
    meta = {
        "format": 1,
        "license": "cc-by-40",
        "creatures": "SRD 5.2.1",
        "terrains": "Open5e srd-2014",
    }
    lines = ",\n".join("  " + json.dumps(m, separators=(",", ":")) for m in monsters)
    out.write_text(f'{{"meta":{json.dumps(meta)},"monsters":[\n{lines}\n]}}\n', encoding="utf-8", newline="\n")
    print(f"{len(monsters)} monsters; no terrain known for: {', '.join(left_out)}")


if __name__ == "__main__":
    main()
