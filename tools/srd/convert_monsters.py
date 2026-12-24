"""Build AzeRPG's bundled monster list for story encounters.

Keeps only a name, size, type, challenge rating, armor class, hit points, saving throw bonuses, one
attack and terrains for each creature: no other statistics and no text. The attack is the one that
does the most damage on average, as its name, bonus and damage. The saves are in the order strength,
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
SAVES = ("strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma")


def attack(creature):
    """The creature's hardest attack, such as 'Bite +4, 1d6+2 piercing', or None."""
    best, most = None, 0
    for action in creature["actions"]:
        for hit in action.get("attacks") or []:
            count, die = hit["damage_die_count"], hit["damage_die_type"]
            if not count or not die or hit["to_hit_mod"] is None:
                continue
            bonus = hit["damage_bonus"] or 0
            average = count * (int(die[1:]) + 1) / 2 + bonus
            if average > most:
                most = average
                kind = (hit.get("damage_type") or {}).get("key", "")
                damage = f"{count}{die.lower()}" + (f"{bonus:+d}" if bonus else "")
                best = f"{action['name']} {hit['to_hit_mod']:+d}, {damage} {kind}".strip()
    if best:
        return best
    # A few creatures have an attack only in its text.
    for action in creature["actions"]:
        found = TEXT_ATTACK.search(action["desc"])
        if found:
            hit, damage, kind = found.groups()
            return f"{action['name']} +{hit}, {damage.replace(' ', '')} {kind.lower()}"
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
        hit = attack(creature)
        if hit:
            monster["attack"] = hit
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
