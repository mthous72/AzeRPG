"""Build AzeRPG's bundled list of damaging spells, for the attacks the engine rolls in a fight.

Keeps the numbers only: a spell's level, damage dice, damage type and how it lands (an attack roll, a
saving throw, or always), with no text. SPELLS lists the ones included: those of the SRD 5.2.1 that
deal their damage at once. The source marks other spells' dice, such as Bless's, as damage too.

Usage, from the repository root (needs the network; standard library only):

  python tools/srd/convert_spell_damage.py --out client/assets/srd/spell_damage.json
"""

import argparse
import json
import re
import urllib.request
from pathlib import Path

URL = "https://api.open5e.com/v2/spells/?document__key__in=srd-2024&limit=500&format=json"

SPELLS = [
    "Acid Arrow", "Acid Splash", "Blight", "Burning Hands", "Call Lightning", "Chain Lightning",
    "Chill Touch", "Chromatic Orb", "Circle of Death", "Cloudkill", "Cone of Cold", "Disintegrate",
    "Dissonant Whispers", "Eldritch Blast", "Finger of Death", "Fire Bolt", "Fire Storm", "Fireball",
    "Flame Strike", "Flaming Sphere", "Freezing Sphere", "Guiding Bolt", "Harm", "Hellish Rebuke",
    "Ice Knife", "Ice Storm", "Inflict Wounds", "Insect Plague", "Lightning Bolt", "Magic Missile",
    "Meteor Swarm", "Mind Spike", "Moonbeam", "Poison Spray", "Produce Flame", "Ray of Frost",
    "Ray of Sickness", "Sacred Flame", "Scorching Ray", "Shatter", "Shocking Grasp",
    "Sorcerous Burst", "Spirit Guardians", "Starry Wisp", "Sunbeam", "Sunburst", "Thunderwave",
    "Vampiric Touch", "Vicious Mockery", "Vitriolic Sphere",
]

# Marked in the source as both an attack and a save; the SRD's first roll for it.
ATTACK_FIRST = {"Ice Knife"}

# Extra dice, of the spell's own size, for each slot level above its own (SRD 5.2.1
# spells.md, Using a Higher-Level Spell Slot). Ice Knife's cold damage and Chain Lightning's
# extra targets are not modelled.
UPCAST = {
    "Acid Arrow": 1,
    "Blight": 1,
    "Burning Hands": 1,
    "Call Lightning": 1,
    "Chromatic Orb": 1,
    "Circle of Death": 2,
    "Cloudkill": 1,
    "Cone of Cold": 1,
    "Disintegrate": 3,
    "Dissonant Whispers": 1,
    "Fireball": 1,
    "Flame Strike": 1,
    "Flaming Sphere": 1,
    "Freezing Sphere": 1,
    "Guiding Bolt": 1,
    "Hellish Rebuke": 1,
    "Ice Storm": 1,
    "Inflict Wounds": 1,
    "Insect Plague": 1,
    "Lightning Bolt": 1,
    "Mind Spike": 1,
    "Moonbeam": 1,
    "Ray of Sickness": 1,
    "Shatter": 1,
    "Spirit Guardians": 1,
    "Thunderwave": 1,
    "Vampiric Touch": 1,
    "Vitriolic Sphere": 2,
}
# Extra darts or rays for each slot level above.
MORE = {
    "Magic Missile": 1,
    "Scorching Ray": 1,
}


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, required=True)
    out = parser.parse_args().out
    request = urllib.request.Request(URL, headers={"User-Agent": "azerpg-srd-converter"})
    with urllib.request.urlopen(request, timeout=120) as response:
        data = json.load(response)
    if data["next"] or len(data["results"]) != data["count"]:
        raise SystemExit("the reply is not the whole list")
    found = {spell["name"]: spell for spell in data["results"]}
    rows = []
    for name in SPELLS:
        spell = found[name]
        save = spell["saving_throw_ability"]
        row = {
            "name": name, "level": spell["level"],
            "damage": spell["damage_roll"].replace(" ", ""), "type": spell["damage_types"][0],
        }
        if save and name not in ATTACK_FIRST:
            row["save"] = save
            if re.search(r"half as much|half the (initial )?damage", spell["desc"], re.I):
                row["half"] = True
        elif spell["attack_roll"]:
            row["attack"] = True
        # A cantrip grows at character levels 5, 11 and 17, by dice or by beams.
        if spell["level"] == 0:
            grown = {o["type"]: o for o in spell["casting_options"]}
            steps = [grown[f"player_level_{level}"] for level in (5, 11, 17)]
            if all(step["damage_roll"] for step in steps):
                row["grows"] = [step["damage_roll"].replace(" ", "") for step in steps]
            elif all(step["target_count"] for step in steps):
                row["beams"] = [step["target_count"] for step in steps]
        elif name in ("Magic Missile", "Scorching Ray"):
            row["count"] = spell["target_count"]
        if name in UPCAST:
            row["upcast"] = UPCAST[name]
        if name in MORE:
            row["more"] = MORE[name]
        rows.append(row)
    meta = {"format": 1, "license": "cc-by-40", "spells": "SRD 5.2.1"}
    lines = ",\n".join("  " + json.dumps(row, separators=(",", ":")) for row in rows)
    out.write_text(f'{{"meta":{json.dumps(meta)},"spells":[\n{lines}\n]}}\n', encoding="utf-8", newline="\n")
    print(f"{len(rows)} spells")


if __name__ == "__main__":
    main()
