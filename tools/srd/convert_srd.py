"""Convert the SRD 5.2.1 rules data into AzeRPG's bundled character sheet asset (#406).

Downloads the System Reference Document 5.2.1 ("SRD 5.2.1", the 2024 fifth edition rules)
from the Open5e API (document srd-2024, licensed CC-BY-4.0), keeps only names and numbers
(classes, levels, subclasses, species, backgrounds, feats, equipment, and spell names, levels,
schools and class lists), and writes one deterministic JSON file. No spell, feature, trait or
item text is kept.

The numbers are cross-checked against the 5e-bits 2024 data (5e-srd-api, MIT code). That
data is only compared, never written: per class and level the proficiency bonus, spell slots,
cantrips and prepared spells; per class the saving throws and spellcasting ability; and the
spell set (name, level, classes); and, per class, the multiclassing prerequisites and
proficiencies (#870). A difference stops the script unless ALLOWED_DIFFERENCES
lists it, with a comment saying how it was checked against the SRD 5.2.1 PDF.

Usage, from the repository root:

  python tools/srd/convert_srd.py --out client/assets/srd/srd-5.2.1.json

Options:

  --cache DIR     keep the raw downloads in DIR (one JSON file per request)
  --offline       convert from --cache without the network
  --bits-ref REF  the 5e-bits git ref to cross-check against (default main)
  --add-species-51 FILE
                  add or refresh the six SRD 5.1 species in the asset FILE and stop

Six species that are in the SRD 5.1 (the 2014 rules, CC-BY-4.0) but not in the SRD 5.2.1 are added
from the Open5e document srd-2014: Half-Elf, Half-Orc, High Elf, Hill Dwarf, Lightfoot Halfling and
Rock Gnome. Each carries "source": "srd-5.1", its ability score increases ("ability_bonuses", and
"ability_choice" for Half-Elf's two free +1s), size, speed and trait names.
--add-species-51 FILE merges just those six into an existing asset without redoing the rest.

Running it again gives a byte-identical file apart from meta.retrieved. The license text is
client/assets/srd/LICENSE.txt; CREDITS.md says what is bundled and how to regenerate it.
Python 3 standard library only.
"""

import argparse
import datetime
import json
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

OPEN5E = "https://api.open5e.com"
DOCUMENT = "srd-2024"
PREFIX = DOCUMENT + "_"
LICENSE_KEY = "cc-by-40"
DOCUMENT_51 = "srd-2014"
BITS = "https://raw.githubusercontent.com/5e-bits/5e-srd-api/{ref}/packages/5e-database/src/2024/en/{name}"
USER_AGENT = "azerpg-srd-converter"
FORMAT = 1

ABILITIES = ["strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"]
BITS_ABILITIES = {a[:3]: a for a in ABILITIES}

# The 18 skills of the SRD 5.2.1 rules glossary: key, name, ability.
SKILLS = [
    ("acrobatics", "Acrobatics", "dexterity"),
    ("animal-handling", "Animal Handling", "wisdom"),
    ("arcana", "Arcana", "intelligence"),
    ("athletics", "Athletics", "strength"),
    ("deception", "Deception", "charisma"),
    ("history", "History", "intelligence"),
    ("insight", "Insight", "wisdom"),
    ("intimidation", "Intimidation", "charisma"),
    ("investigation", "Investigation", "intelligence"),
    ("medicine", "Medicine", "wisdom"),
    ("nature", "Nature", "intelligence"),
    ("perception", "Perception", "wisdom"),
    ("performance", "Performance", "charisma"),
    ("persuasion", "Persuasion", "charisma"),
    ("religion", "Religion", "intelligence"),
    ("sleight-of-hand", "Sleight of Hand", "dexterity"),
    ("stealth", "Stealth", "dexterity"),
    ("survival", "Survival", "wisdom"),
]
SKILL_BY_NAME = {name.lower(): key for key, name, _ in SKILLS}

# Spellcasting ability per class (the classes' Spellcasting features), cross-checked against
# 5e-bits spellcasting.spellcasting_ability.
SPELLCASTING_ABILITY = {
    "bard": "charisma",
    "cleric": "wisdom",
    "druid": "wisdom",
    "paladin": "charisma",
    "ranger": "wisdom",
    "sorcerer": "charisma",
    "warlock": "charisma",
    "wizard": "intelligence",
}
CASTER_KIND = {"FULL": "full", "HALF": "half", "PACT": "pact", "NONE": None}

# Multiclassing (ADR-021, #870). Prerequisites are read from each class's Primary Ability row
# ("Strength or Dexterity" is any one, every other row is all of them) and the score needed is the
# SRD's Multiclassing > Prerequisites rule.
MULTICLASS_MINIMUM_SCORE = 13
MULTICLASS_RULE_URL = OPEN5E + "/v2/rules/" + PREFIX + "multiclassing_spellcasting/?format=json"

# What a class gives a character who takes it as a later class: each class's "As a Multiclass
# Character" entry in the SRD 5.2.1, typed in by hand (ADR-021 point 4) and proved by the
# 5e-bits cross-check. Names and counts only. "skills" is how many skills the character picks and
# "skill_list" where from: "any" skill, or the class's own skill list ("class").
MULTICLASS_PROFICIENCIES = {
    "barbarian": {"armor": ["shield"], "weapons": ["martial"]},
    "bard": {"armor": ["light"], "skills": 1, "skill_list": "any",
             "tool_choices": [{"count": 1, "kind": "musical-instrument"}]},
    "cleric": {"armor": ["light", "medium", "shield"]},
    "druid": {"armor": ["light", "shield"]},
    "fighter": {"armor": ["light", "medium", "shield"], "weapons": ["martial"]},
    "monk": {},
    "paladin": {"armor": ["light", "medium", "shield"], "weapons": ["martial"]},
    "ranger": {"armor": ["light", "medium", "shield"], "weapons": ["martial"],
               "skills": 1, "skill_list": "class"},
    "rogue": {"armor": ["light"], "tools": ["thieves-tools"], "skills": 1, "skill_list": "class"},
    "sorcerer": {},
    "warlock": {"armor": ["light"]},
    "wizard": {},
}

# Which classes add to the Multiclass Spellcaster level (Multiclassing > Spellcasting): every
# level of a "full" class, half the levels (rounded up) of a "half" class. Warlock's Pact Magic
# is a separate pool and adds nothing. Checked against the SRD text by the converter.
MULTICLASS_CONTRIBUTION = {
    "bard": "full", "cleric": "full", "druid": "full", "sorcerer": "full", "wizard": "full",
    "paladin": "half", "ranger": "half",
    "barbarian": "none", "fighter": "none", "monk": "none", "rogue": "none",
    "warlock": "none",
}

BITS_PROFICIENCIES = {
    "light-armor": ("armor", "light"),
    "medium-armor": ("armor", "medium"),
    "shields": ("armor", "shield"),
    "martial-weapons": ("weapons", "martial"),
    "tool-thieves-tools": ("tools", "thieves-tools"),
}

# Words the Open5e core traits tables split in two (PDF extraction). Each fix is printed.
TEXT_FIXES = {
    "In sight": "Insight",
    "Na ture": "Nature",
    "Ar mor": "Armor",
    "Ar rows": "Arrows",
    "Ar cane": "Arcane",
}

# The SRD weapons table lists the Dart as a simple ranged weapon; it has no Ammunition
# property, so the Ammunition rule alone would call it melee.
RANGED_WITHOUT_AMMUNITION = {"dart"}

# Items left out of the asset: magic items, a vehicle sold as a wondrous item, and a
# duplicate potion entry with no cost.
EXCLUDED_ITEMS = {"airship", "ioun-stone", "potion-of-giant-strength", "potions-of-healing", "spell-scroll"}

# Cross-check differences confirmed against the SRD 5.2.1 PDF, as printed by the script.
ALLOWED_DIFFERENCES = set()

EXPECTED = {
    "classes": 12,
    "subclasses": 12,
    "species": 9,
    "species_51": 6,
    "backgrounds": 4,
    "feats": 17,
    "spells": 339,
    "armor": 13,
}

# The 15 SRD 5.2.1 conditions (#876): a key, a name and flags only, no rules text (ADR-012
# point 2). Written from the SRD 5.2.1 "Rules Glossary"; the flags say what the engine may ask:
#   checks   - disadvantage on ability checks
#   attacks  - disadvantage on the creature's own attack rolls, and not on checks
#   fails    - the ability saving throws it fails automatically
#   speed0   - its Speed becomes 0
#   implies  - the conditions it includes
#   levels   - it has levels (Exhaustion)
CONDITIONS = [
    # key, name, checks, attacks, fails, speed0, implies, levels
    ("blinded", "Blinded", False, True, [], False, [], False),
    ("charmed", "Charmed", False, False, [], False, [], False),
    ("deafened", "Deafened", False, False, [], False, [], False),
    ("exhaustion", "Exhaustion", False, False, [], False, [], True),
    ("frightened", "Frightened", True, False, [], False, [], False),
    ("grappled", "Grappled", False, False, [], True, [], False),
    ("incapacitated", "Incapacitated", False, False, [], False, [], False),
    ("invisible", "Invisible", False, False, [], False, [], False),
    ("paralyzed", "Paralyzed", False, False, ["strength", "dexterity"], True, ["incapacitated"], False),
    ("petrified", "Petrified", False, False, ["strength", "dexterity"], True, ["incapacitated"], False),
    ("poisoned", "Poisoned", True, False, [], False, [], False),
    ("prone", "Prone", False, True, [], False, [], False),
    ("restrained", "Restrained", False, True, [], True, [], False),
    ("stunned", "Stunned", False, False, ["strength", "dexterity"], False, ["incapacitated"], False),
    ("unconscious", "Unconscious", False, False, ["strength", "dexterity"], True, ["incapacitated", "prone"], False),
]


def convert_conditions():
    return [{
        "key": key,
        "name": name,
        "disadvantage_on_checks": checks,
        "disadvantage_on_attacks_only": attacks,
        "auto_fail_saves": fails,
        "speed_zero": speed0,
        "implies": implies,
        "has_levels": levels,
    } for key, name, checks, attacks, fails, speed0, implies, levels in CONDITIONS]


ORDINALS = {"1st": 1, "2nd": 2, "3rd": 3, "4th": 4, "5th": 5, "6th": 6, "7th": 7, "8th": 8, "9th": 9}


class ConversionError(Exception):
    pass


def fail(message):
    raise ConversionError(message)


class Source:
    """Fetches JSON, optionally through a cache folder, optionally offline."""

    def __init__(self, cache, offline):
        self.cache = Path(cache) if cache else None
        self.offline = offline
        if offline and not self.cache:
            fail("--offline needs --cache")
        if self.cache:
            self.cache.mkdir(parents=True, exist_ok=True)

    def _cache_file(self, url):
        name = re.sub(r"[^A-Za-z0-9._-]+", "_", url.split("://", 1)[-1])
        return self.cache / (name[:180] + ".json")

    def get(self, url):
        cached = self._cache_file(url) if self.cache else None
        if cached and cached.exists():
            return json.loads(cached.read_text(encoding="utf-8"))
        if self.offline:
            fail(f"not in the cache: {url}")
        request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": "application/json"})
        with urllib.request.urlopen(request, timeout=60) as response:
            text = response.read().decode("utf-8")
        data = json.loads(text)
        if cached:
            cached.write_text(text, encoding="utf-8")
        return data

    def open5e(self, endpoint, **params):
        """Every result of a paged Open5e v2 list whose key belongs to the document."""
        query = {"document__key": DOCUMENT, "limit": 200, "format": "json", **params}
        url = f"{OPEN5E}/v2/{endpoint}/?{urllib.parse.urlencode(query)}"
        results = []
        while url:
            page = self.get(url)
            results.extend(page["results"])
            url = page.get("next")
        # Some endpoints ignore the document filter, so filter by key as well.
        return sorted((r for r in results if r["key"].startswith(PREFIX)), key=lambda r: r["key"])


def strip_key(key):
    if not key.startswith(PREFIX):
        fail(f"unexpected key {key}")
    return key[len(PREFIX):]


def fix_text(text, where):
    for wrong, right in TEXT_FIXES.items():
        if wrong in text:
            print(f"  text fix in {where}: {wrong!r} -> {right!r}")
            text = text.replace(wrong, right)
    return text


def number(text):
    value = float(text)
    return int(value) if value == int(value) else value


def ability_list(text, where):
    """Ability keys named in text, in order ("Strength and Constitution")."""
    found = []
    for word in re.findall(r"[A-Za-z]+", text):
        if word.lower() in ABILITIES:
            found.append(word.lower())
    if not found:
        fail(f"no abilities in {where}: {text!r}")
    return found


def skill_key(name, where):
    key = SKILL_BY_NAME.get(name.strip().lower())
    if key is None:
        fail(f"unknown skill {name!r} in {where}")
    return key


def split_list(text):
    """Splits "A, B, and C" or "A, B, or C" or "A and B" into parts."""
    parts = []
    for part in re.split(r",\s*", text):
        part = re.sub(r"^(?:and|or)\s+", "", part.strip())
        if " and " in part and "," not in text:
            parts.extend(p.strip() for p in part.split(" and "))
        elif part:
            parts.append(part)
    return [p for p in parts if p]


def core_table(text):
    rows = {}
    for line in text.splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) == 2 and cells[0] and not set(cells[0]) <= {"-"}:
            rows[cells[0]] = cells[1]
    return rows


class ItemIndex:
    """Matches equipment option names to item keys."""

    def __init__(self, items):
        self.by_name = {}
        ambiguous = set()
        for item in items:
            for form in self._forms(item["name"]):
                if form in self.by_name and self.by_name[form] != item["key"]:
                    ambiguous.add(form)
                self.by_name[form] = item["key"]
        for form in ambiguous:
            del self.by_name[form]
        self.names = {item["key"]: item["name"] for item in items}
        self.unmatched = []

    @staticmethod
    def _normal(text):
        text = re.sub(r"\([^)]*\)?", "", text)
        return re.sub(r"\s+", " ", text).strip().lower()

    def _forms(self, name):
        base = self._normal(name)
        forms = {base}
        if ", " in base:
            head, tail = base.split(", ", 1)
            forms.add(f"{tail} {head}")
        return forms

    def match(self, text):
        base = self._normal(text)
        for candidate in (base, base[:-1] if base.endswith("s") else None, base[:-2] if base.endswith("es") else None):
            if candidate and candidate in self.by_name:
                return self.by_name[candidate]
        return None


def parse_equipment(text, index, where):
    """Parses "Choose A or B: (A) ...; or (B) 75 GP" into options."""
    text = fix_text(text.replace("*", ""), where)
    options = []
    for label, body in re.findall(r"\(([A-C])\)\s*(.*?)(?=;?\s*(?:or\s+)?\([A-C]\)|$)", text):
        body = body.strip().rstrip(";").strip()
        items = []
        gold = 0
        for part in split_list(body):
            gp = re.fullmatch(r"(\d+)\s*GP", part)
            if gp:
                gold += int(gp.group(1))
                continue
            quantity = 1
            counted = re.fullmatch(r"(\d+)\s+(.*)", part)
            if counted:
                quantity, part = int(counted.group(1)), counted.group(2)
            key = index.match(part)
            if key is None:
                index.unmatched.append(f"{where}: {part}")
                items.append({"item": None, "name": part, "quantity": quantity})
                continue
            detail = re.search(r"\(([^)]*)\)", part)
            name = index.names[key]
            if detail:
                plain = re.sub(r"\s*\([^)]*\)?", "", name).strip()
                name = f"{plain} ({detail.group(1)})"
            # "20 Arrows" is one "Arrows (20)" bundle, not twenty.
            bundle = re.search(r"\((\d+)\)$", index.names[key])
            if bundle and quantity % int(bundle.group(1)) == 0:
                quantity //= int(bundle.group(1))
            items.append({"item": key, "name": name, "quantity": quantity})
        options.append({"label": label, "items": items, "gold": gold})
    if len(options) < 2:
        fail(f"could not parse equipment options in {where}: {text!r}")
    return options


def parse_skill_choices(text, where):
    text = fix_text(text, where)
    any_match = re.fullmatch(r"Choose any (\d+) skills?", text.strip())
    if any_match:
        return {"count": int(any_match.group(1)), "from": []}
    listed = re.fullmatch(r"Choose (\d+):\s*(.*)", text.strip())
    if not listed:
        fail(f"could not parse skill choices in {where}: {text!r}")
    keys = [skill_key(name, where) for name in split_list(listed.group(2))]
    return {"count": int(listed.group(1)), "from": sorted(keys)}


def column(feature):
    return {row["level"]: row["column_value"] for row in feature["data_for_class_table"]}


def convert_multiclass(key, primary_text, skill_choices, where):
    """A class's multiclassing data: prerequisites, proficiencies gained, caster contribution."""
    if key not in MULTICLASS_PROFICIENCIES or key not in MULTICLASS_CONTRIBUTION:
        fail(f"{where}: no multiclass proficiencies or caster contribution typed in")
    given = MULTICLASS_PROFICIENCIES[key]
    abilities = ability_list(primary_text, where)
    if len(abilities) == 1:
        mode = "all"
    elif " or " in primary_text:
        mode = "any"
    elif " and " in primary_text:
        mode = "all"
    else:
        fail(f"{where}: cannot tell whether {primary_text!r} needs one ability or all")
    skills = given.get("skills", 0)
    from_list = []
    if skills and given["skill_list"] == "class":
        from_list = list(skill_choices["from"])
        if not from_list:
            fail(f"{where}: the class skill list is empty")
    return {
        "prerequisites": {"minimum": MULTICLASS_MINIMUM_SCORE, "mode": mode, "abilities": abilities},
        "proficiencies": {
            "armor": list(given.get("armor", [])),
            "weapons": list(given.get("weapons", [])),
            "tools": list(given.get("tools", [])),
            "tool_choices": [dict(c) for c in given.get("tool_choices", [])],
            "skill_choices": {"count": skills, "from": from_list},
        },
        "caster_contribution": MULTICLASS_CONTRIBUTION[key],
    }


def convert_multiclass_slots(source):
    """The SRD's Multiclass Spellcaster table: nine slot counts for each caster level 1 to 20."""
    text = source.get(MULTICLASS_RULE_URL)["desc"]
    rows = []
    for line in text.splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) == 10 and cells[0].isdigit():
            # The table leaves a level with no slot as a dash; that is 0.
            rows.append({"caster_level": int(cells[0]),
                         "spell_slots": [int(c) if c.isdigit() else 0 for c in cells[1:]]})
    if [r["caster_level"] for r in rows] != list(range(1, 21)):
        fail("the Multiclass Spellcaster table does not have caster levels 1 to 20")
    return rows, text


# Feature names Open5e has wrong, by class, level and name, as the SRD 5.2.1 has them.
FEATURE_NAMES = {
    ("monk", 2, "Unarmoed Movement"): "Unarmored Movement",
    ("monk", 3, "Stunning Strike"): "Deflect Attacks",
    ("fighter", 13, "Studdied Attacks"): "Studied Attacks",
}


def convert_class(raw, subclass_raw, index):
    key = strip_key(raw["key"])
    where = f"class {key}"
    features = raw["features"]
    traits = [f for f in features if f["feature_type"] == "CORE_TRAITS_TABLE"]
    if len(traits) != 1:
        fail(f"{where}: expected one core traits table")
    table = core_table(fix_text(traits[0]["desc"], where))
    for needed in ("Primary Ability", "Saving Throw Proficiencies", "Skill Proficiencies", "Weapon Proficiencies", "Armor Training", "Starting Equipment"):
        if needed not in table:
            fail(f"{where}: core traits table has no {needed!r} row")

    prof = {}
    slots = {n: {} for n in range(1, 10)}
    cantrips = {}
    prepared = {}
    pact_slots = {}
    pact_level = {}
    for f in features:
        kind = f["feature_type"]
        if kind == "PROFICIENCY_BONUS":
            prof = {lv: int(v.lstrip("+")) for lv, v in column(f).items()}
        elif kind == "SPELL_SLOTS":
            slots[ORDINALS[f["name"]]] = {lv: int(v) for lv, v in column(f).items() if v.strip() not in ("", "-", "—")}
        elif kind == "CLASS_TABLE_DATA" and f["name"] == "Cantrips":
            cantrips = {lv: int(v) for lv, v in column(f).items()}
        elif kind == "CLASS_TABLE_DATA" and f["name"] == "Prepared Spells":
            prepared = {lv: int(v) for lv, v in column(f).items()}
        elif kind == "CLASS_TABLE_DATA" and f["name"] == "Spell Slots":
            pact_slots = {lv: int(v) for lv, v in column(f).items()}
        elif kind == "CLASS_TABLE_DATA" and f["name"] == "Slot Level":
            pact_level = {lv: ORDINALS[v] for lv, v in column(f).items()}

    level_features = [f for f in features if f["feature_type"] == "CLASS_LEVEL_FEATURE"]
    levels = []
    for level in range(1, 21):
        if level not in prof:
            fail(f"{where}: no proficiency bonus at level {level}")
        gained = [f["name"] for f in level_features if any(g["level"] == level for g in f["gained_at"])]
        gained = [FEATURE_NAMES.get((key, level, name), name) for name in gained]
        row_slots = [slots[n].get(level, 0) for n in range(1, 10)]
        if pact_slots:
            row_slots = [0] * 9
            row_slots[pact_level[level] - 1] = pact_slots[level]
        levels.append({
            "level": level,
            "proficiency_bonus": prof[level],
            "features": gained,
            "cantrips": cantrips.get(level, 0),
            "prepared_spells": prepared.get(level, 0),
            "spell_slots": row_slots,
            "asi": "Ability Score Improvement" in gained,
        })

    caster = CASTER_KIND[raw["caster_type"]]
    sub_key = strip_key(subclass_raw["key"])
    sub_features = sorted(
        ({"level": g["level"], "name": f["name"]}
         for f in subclass_raw["features"] if f["feature_type"] == "CLASS_LEVEL_FEATURE"
         for g in f["gained_at"]),
        key=lambda x: (x["level"], x["name"]),
    )
    tools = table.get("Tool Proficiencies")
    skill_choices = parse_skill_choices(table["Skill Proficiencies"], where)
    return {
        "key": key,
        "name": raw["name"],
        "hit_die": int(raw["hit_dice"].lstrip("Dd")),
        "primary_abilities": ability_list(table["Primary Ability"], where),
        # The core traits table, not the class's saving_throws field: that field lists the
        # primary abilities for Fighter and Monk (the 5e-bits cross-check catches this).
        "saving_throws": ability_list(table["Saving Throw Proficiencies"], where),
        "skill_choices": skill_choices,
        "weapon_proficiencies": table["Weapon Proficiencies"],
        "armor_training": table["Armor Training"],
        "tool_proficiencies": tools,
        "starting_equipment": parse_equipment(table["Starting Equipment"], index, where),
        "spellcasting": {"kind": caster, "ability": SPELLCASTING_ABILITY[key]} if caster else None,
        "multiclass": convert_multiclass(key, table["Primary Ability"], skill_choices, where),
        "subclass": {"key": sub_key, "name": subclass_raw["name"], "features": sub_features},
        "levels": levels,
    }


def convert_species(raw):
    key = strip_key(raw["key"])
    size = speed = None
    traits = []
    for t in raw["traits"]:
        if t.get("type") == "SIZE":
            text = re.sub(r"\([^)]*\)", "", t["desc"]).split(",")[0]
            size = re.sub(r"\s+", " ", text).strip()
        elif t.get("type") == "SPEED":
            speed = int(re.match(r"\s*(\d+)", t["desc"]).group(1))
        else:
            traits.append(t["name"])
    if not size or speed is None:
        fail(f"species {key}: no size or speed")
    return {"key": key, "name": raw["name"], "size": size, "speed": speed, "traits": traits}


# The SRD 5.1 species the 5.2.1 does not have: Open5e key -> (key, name, parent key).
SPECIES_51 = {
    "srd_half-elf": ("half-elf", "Half-Elf", None),
    "srd_half-orc": ("half-orc", "Half-Orc", None),
    "srd_high-elf": ("high-elf", "High Elf", "srd_elf"),
    "srd_hill-dwarf": ("hill-dwarf", "Hill Dwarf", "srd_dwarf"),
    "srd_lightfoot": ("lightfoot-halfling", "Lightfoot Halfling", "srd_halfling"),
    "srd_rock-gnome": ("rock-gnome", "Rock Gnome", "srd_gnome"),
}
# Traits that are not kept: their numbers are in other fields, or they are flavor.
SPECIES_51_DROPPED = {"Ability Score Increase", "Speed", "Size", "Age", "Alignment", "Languages"}
ABILITY_WORDS = ("strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma")


def species_51_bonuses(desc, where):
    """({ability: n}, choice or None) from an "Ability Score Increase" trait."""
    fixed = {}
    for ability, amount in re.findall(r"(\w+) score increases by (\d+)", desc):
        key = ability.lower()
        if key not in ABILITY_WORDS:
            fail(f"{where}: unknown ability {ability!r} in {desc!r}")
        fixed[key] = int(amount)
    choice = None
    m = re.search(r"(one|two|three) other ability scores? of your choice increases? by (\d+)", desc)
    if m:
        count = {"one": 1, "two": 2, "three": 3}[m.group(1)]
        choice = {"count": count, "amount": int(m.group(2)), "exclude": sorted(fixed)}
    if not fixed and not choice:
        fail(f"{where}: no ability score increase in {desc!r}")
    return fixed, choice


def convert_species_51(source):
    """The six SRD 5.1 species, with ability score increases (subraces include their race's)."""
    document = source.get(f"{OPEN5E}/v2/documents/{DOCUMENT_51}/?format=json")
    licenses = [lic.get("key") for lic in document.get("licenses", [])]
    if LICENSE_KEY not in licenses:
        fail(f"document {DOCUMENT_51} does not list license {LICENSE_KEY}: {licenses}")
    url = f"{OPEN5E}/v2/species/?" + urllib.parse.urlencode(
        {"document__key": DOCUMENT_51, "limit": 200, "format": "json"})
    raw = {}
    while url:
        page = source.get(url)
        for r in page["results"]:
            raw[r["key"]] = r
        url = page.get("next")

    def parts(record):
        by_name = {t["name"]: t["desc"] for t in record["traits"]}
        size = None
        if "Size" in by_name:
            m = re.search(r"[Yy]our size is (\w+(?: or \w+)?)", by_name["Size"])
            size = m.group(1) if m else None
        speed = None
        if "Speed" in by_name:
            speed = int(re.search(r"(\d+)", by_name["Speed"]).group(1))
        traits = [t["name"] for t in record["traits"] if t["name"] not in SPECIES_51_DROPPED]
        bonuses, choice = species_51_bonuses(by_name["Ability Score Increase"], record["key"])
        return size, speed, traits, bonuses, choice

    out = []
    for open5e_key, (key, name, parent_key) in SPECIES_51.items():
        if open5e_key not in raw:
            fail(f"SRD 5.1 species {open5e_key} not found")
        size, speed, traits, bonuses, choice = parts(raw[open5e_key])
        if parent_key:
            p_size, p_speed, p_traits, p_bonuses, p_choice = parts(raw[parent_key])
            size = size or p_size
            speed = speed if speed is not None else p_speed
            traits = p_traits + traits
            merged = dict(p_bonuses)
            for ability, amount in bonuses.items():
                merged[ability] = merged.get(ability, 0) + amount
            bonuses, choice = merged, choice or p_choice
        if not size or speed is None:
            fail(f"species {key}: no size or speed")
        record = {
            "key": key, "name": name, "size": size, "speed": speed, "traits": traits,
            "ability_bonuses": dict(sorted(bonuses.items())), "source": "srd-5.1",
        }
        if choice:
            record["ability_choice"] = choice
        out.append(record)
    return sorted(out, key=lambda r: r["key"])


def merge_species_51(data, source):
    """[data] with its SRD 5.1 species replaced by a fresh conversion."""
    data["species"] = [s for s in data["species"] if s.get("source") != "srd-5.1"]
    data["species"] += convert_species_51(source)
    data["species"].sort(key=lambda r: r["key"])
    data["meta"]["species_51"] = (
        f"Open5e API v2, document {DOCUMENT_51} (SRD 5.1, CC-BY-4.0): half-elf, half-orc, high-elf, "
        "hill-dwarf, lightfoot-halfling, rock-gnome")
    return data


def convert_background(raw, index):
    key = strip_key(raw["key"])
    where = f"background {key}"
    out = {"key": key, "name": raw["name"]}
    for b in raw["benefits"]:
        kind = b["type"]
        if kind == "ability_score":
            out["ability_options"] = ability_list(b["desc"], where)
        elif kind == "equipment":
            out["equipment"] = parse_equipment(b["desc"], index, where)
        elif kind == "feat":
            out["feat"] = b["desc"].strip()
        elif kind == "skill_proficiency":
            out["skills"] = [skill_key(n, where) for n in split_list(b["desc"])]
        elif kind == "tool_proficiency":
            out["tool"] = b["desc"].strip()
    for needed in ("ability_options", "equipment", "feat", "skills", "tool"):
        if needed not in out:
            fail(f"{where}: no {needed}")
    if len(out["ability_options"]) != 3 or len(out["skills"]) != 2:
        fail(f"{where}: expected 3 abilities and 2 skills")
    return out


def clean_item_name(name):
    name = re.sub(r"\s*\(\d+(?:\.\d+)?\s*GP\)$", "", name)
    if name.count(")") > name.count("("):
        name = name.replace(")", "")
    return name.strip()


def convert_weapon(raw):
    names = [p["property"]["name"] for p in raw["properties"] if p["property"].get("type") != "Mastery"]
    properties = []
    for p in raw["properties"]:
        prop = p["property"]
        if prop.get("type") == "Mastery":
            continue
        detail = p.get("detail")
        properties.append(f"{prop['name']} ({detail})" if detail else prop["name"])
    key = strip_key(raw["key"])
    return {
        "damage": raw["damage_dice"],
        "damage_type": raw["damage_type"]["key"],
        "simple": bool(raw["is_simple"]),
        "ranged": "Ammunition" in names or key in RANGED_WITHOUT_AMMUNITION,
        "properties": sorted(properties),
    }


def convert_items(items_raw, armor_raw, weapons_raw):
    armor = {strip_key(a["key"]): a for a in armor_raw}
    weapons = {strip_key(w["key"]): w for w in weapons_raw if not w.get("is_improvised")}
    out = []
    for raw in items_raw:
        key = strip_key(raw["key"])
        if key in EXCLUDED_ITEMS:
            continue
        item = {
            "key": key,
            "name": clean_item_name(raw["name"]),
            "category": raw["category"]["key"],
            "cost_gp": number(raw["cost"]),
            "weight": number(raw["weight"]),
            "armor": None,
            "weapon": None,
        }
        armor_key = strip_key(raw["armor"]["key"]) if raw.get("armor") else (key if key in armor else None)
        if armor_key:
            a = armor[armor_key]
            item["armor"] = {
                "category": "shield" if armor_key == "shield" else a["category"],
                "base": a["ac_base"],
                "add_dex": bool(a["ac_add_dexmod"]),
                "dex_cap": a["ac_cap_dexmod"],
                "strength": a["strength_score_required"],
                "stealth_disadvantage": bool(a["grants_stealth_disadvantage"]),
            }
        weapon_key = strip_key(raw["weapon"]["key"]) if raw.get("weapon") else (key if key in weapons else None)
        if weapon_key and weapon_key in weapons:
            item["weapon"] = convert_weapon(weapons[weapon_key])
        out.append(item)
    missing_armor = set(armor) - {i["key"] for i in out if i["armor"]}
    missing_weapons = set(weapons) - {i["key"] for i in out if i["weapon"]}
    if missing_armor or missing_weapons:
        fail(f"armor or weapons with no item: {sorted(missing_armor | missing_weapons)}")
    return out


def convert_spells(raw):
    return [{
        "key": strip_key(s["key"]),
        "name": s["name"],
        "level": int(s["level"]),
        "school": s["school"]["key"],
        "classes": sorted(strip_key(c["key"]) for c in s["classes"]),
    } for s in raw]


def cross_check(data, source, ref):
    """Differences between the converted data and 5e-bits, as strings."""
    levels = source.get(BITS.format(ref=ref, name="5e-SRD-Levels.json"))
    spells = source.get(BITS.format(ref=ref, name="5e-SRD-Spells.json"))
    classes = source.get(BITS.format(ref=ref, name="5e-SRD-Classes.json"))
    diffs = []
    ours = {c["key"]: c for c in data["classes"]}
    for row in levels:
        if row.get("subclass"):
            continue
        cls = ours.get(row["class"]["index"])
        if cls is None:
            diffs.append(f"5e-bits class {row['class']['index']} is not converted")
            continue
        mine = cls["levels"][row["level"] - 1]
        where = f"{cls['key']} level {row['level']}"
        if row["prof_bonus"] != mine["proficiency_bonus"]:
            diffs.append(f"{where}: proficiency bonus {mine['proficiency_bonus']} != {row['prof_bonus']}")
        casting = row.get("spellcasting") or {}
        theirs_slots = [casting.get(f"spell_slots_level_{n}", 0) for n in range(1, 10)]
        if theirs_slots != mine["spell_slots"]:
            diffs.append(f"{where}: slots {mine['spell_slots']} != {theirs_slots}")
        if casting.get("cantrips_known", 0) != mine["cantrips"]:
            diffs.append(f"{where}: cantrips {mine['cantrips']} != {casting.get('cantrips_known', 0)}")
        if casting.get("prepared_spells", 0) != mine["prepared_spells"]:
            diffs.append(f"{where}: prepared {mine['prepared_spells']} != {casting.get('prepared_spells', 0)}")
    for c in classes:
        cls = ours.get(c["index"])
        if cls is None:
            continue
        saves = sorted(BITS_ABILITIES[s["index"]] for s in c["saving_throws"])
        if saves != sorted(cls["saving_throws"]):
            diffs.append(f"{cls['key']}: saving throws {sorted(cls['saving_throws'])} != {saves}")
        theirs_ability = BITS_ABILITIES[c["spellcasting"]["spellcasting_ability"]["index"]] if c.get("spellcasting") else None
        mine_ability = cls["spellcasting"]["ability"] if cls["spellcasting"] else None
        if theirs_ability != mine_ability:
            diffs.append(f"{cls['key']}: spellcasting ability {mine_ability} != {theirs_ability}")
    mine_spells = {(s["name"].lower(), s["level"], tuple(s["classes"])) for s in data["spells"]}
    theirs_spells = {(s["name"].lower(), int(s["level"]), tuple(sorted(c["index"] for c in s["classes"]))) for s in spells}
    for extra in sorted(mine_spells - theirs_spells):
        diffs.append(f"spell only in Open5e: {extra}")
    for extra in sorted(theirs_spells - mine_spells):
        diffs.append(f"spell only in 5e-bits: {extra}")
    return diffs


def bits_multiclass(entry):
    """A 5e-bits multi_classing record: prerequisites and the proficiencies it gives."""
    if "prerequisite_options" in entry:
        mode, picks = "any", entry["prerequisite_options"]["from"]["options"]
    else:
        mode, picks = "all", entry.get("prerequisites", [])
    minimums = {p["minimum_score"] for p in picks}
    abilities = sorted(BITS_ABILITIES[p["ability_score"]["index"]] for p in picks)
    prof = {"armor": set(), "weapons": set(), "tools": set(), "skills": set(), "skill_count": 0, "tool_choices": []}
    for p in entry.get("proficiencies", []):
        group, name = BITS_PROFICIENCIES[p["index"]]
        prof[group].add(name)
    for choice in entry.get("proficiency_choices", []):
        names = [o["item"]["index"] for o in choice["from"]["options"]]
        if all(n.startswith("skill-") for n in names):
            prof["skills"] = {n[len("skill-"):] for n in names}
            prof["skill_count"] = choice["choose"]
        else:
            prof["tool_choices"].append(choice["choose"])
    return mode, minimums, abilities, prof


def cross_check_multiclass(data, source, ref, rule_text):
    """Differences between the multiclassing data and 5e-bits and the SRD's own tables."""
    classes = source.get(BITS.format(ref=ref, name="5e-SRD-Classes.json"))
    ours = {c["key"]: c for c in data["classes"]}
    all_skills = {key for key, _, _ in SKILLS}
    diffs = []
    for c in classes:
        cls = ours.get(c["index"])
        if cls is None or "multi_classing" not in c:
            diffs.append(f"{c['index']}: no multiclass data to compare")
            continue
        mine = cls["multiclass"]
        mode, minimums, abilities, prof = bits_multiclass(c["multi_classing"])
        pre = mine["prerequisites"]
        where = cls["key"]
        if (pre["mode"], {pre["minimum"]}, sorted(pre["abilities"])) != (mode, minimums, abilities):
            diffs.append(f"{where}: prerequisites {pre} != {mode} {sorted(minimums)} {abilities}")
        mp = mine["proficiencies"]
        for group in ("armor", "weapons", "tools"):
            if set(mp[group]) != prof[group]:
                diffs.append(f"{where}: multiclass {group} {sorted(mp[group])} != {sorted(prof[group])}")
        choice = mp["skill_choices"]
        resolved = set(choice["from"]) or (all_skills if choice["count"] else set())
        if (choice["count"], resolved) != (prof["skill_count"], prof["skills"]):
            diffs.append(f"{where}: multiclass skill picks {choice['count']} of {sorted(resolved)} != "
                         f"{prof['skill_count']} of {sorted(prof['skills'])}")
        if [t["count"] for t in mp["tool_choices"]] != prof["tool_choices"]:
            diffs.append(f"{where}: multiclass tool picks {mp['tool_choices']} != {prof['tool_choices']}")
    if {c["index"] for c in classes} != set(ours):
        diffs.append("5e-bits and the asset do not have the same classes")

    # The Multiclass Spellcaster table is the full caster progression, so each row must equal
    # the slots of every full caster at that level (themselves checked against 5e-bits above).
    full = [c for c in data["classes"] if c["spellcasting"] and c["spellcasting"]["kind"] == "full"]
    for row in data["multiclass_spell_slots"]:
        for c in full:
            theirs = c["levels"][row["caster_level"] - 1]["spell_slots"]
            if theirs != row["spell_slots"]:
                diffs.append(f"multiclass slots level {row['caster_level']}: {row['spell_slots']} != {c['key']} {theirs}")
    # Who adds to the caster level, read from the SRD sentences and compared with the class kinds.
    names = {c["name"].lower(): c["key"] for c in data["classes"]}
    stated = {}
    for kind, pattern in (("full", r"All your levels in the ([^\n]*?) classes"),
                          ("half", r"Half your levels \(round up\) in the ([^\n]*?) classes")):
        found = re.search(pattern, rule_text)
        if not found:
            diffs.append(f"the SRD spellcasting rule has no {kind} caster sentence")
            continue
        for word in re.split(r",\s*(?:and\s+)?|\s+and\s+", found.group(1)):
            word = word.strip().lower()
            if word not in names:
                diffs.append(f"the SRD names an unknown class {word!r}")
                continue
            stated[names[word]] = kind
    for c in data["classes"]:
        contribution = c["multiclass"]["caster_contribution"]
        if contribution != stated.get(c["key"], "none"):
            diffs.append(f"{c['key']}: caster contribution {contribution} != SRD {stated.get(c['key'], 'none')}")
        kind = c["spellcasting"]["kind"] if c["spellcasting"] else None
        if contribution != (kind if kind in ("full", "half") else "none"):
            diffs.append(f"{c['key']}: caster contribution {contribution} does not match spellcasting kind {kind}")
    return diffs


def check_counts(data, armor_count):
    actual = {
        "classes": len(data["classes"]),
        "subclasses": len({c["subclass"]["key"] for c in data["classes"]}),
        "species": len([s for s in data["species"] if "source" not in s]),
        "species_51": len([s for s in data["species"] if s.get("source") == "srd-5.1"]),
        "backgrounds": len(data["backgrounds"]),
        "feats": len(data["feats"]),
        "spells": len(data["spells"]),
        "armor": armor_count,
    }
    wrong = {k: (actual[k], v) for k, v in EXPECTED.items() if actual[k] != v}
    if wrong:
        fail(f"unexpected counts (got, expected): {wrong}")
    for c in data["classes"]:
        if [lv["level"] for lv in c["levels"]] != list(range(1, 21)):
            fail(f"class {c['key']} does not have levels 1 to 20")
    if not any(i["armor"] and i["armor"]["category"] == "shield" for i in data["items"]):
        fail("no shield")


def convert(source, bits_ref):
    document = source.get(f"{OPEN5E}/v2/documents/{DOCUMENT}/?format=json")
    licenses = [lic.get("key") for lic in document.get("licenses", [])]
    if LICENSE_KEY not in licenses:
        fail(f"document {DOCUMENT} does not list license {LICENSE_KEY}: {licenses}")

    classes_raw = source.open5e("classes")
    items_raw = source.open5e("items")
    armor_raw = source.open5e("armor")
    weapons_raw = source.open5e("weapons")
    items = convert_items(items_raw, armor_raw, weapons_raw)
    index = ItemIndex(items)

    base = [c for c in classes_raw if not c.get("subclass_of")]
    subs = {}
    for c in classes_raw:
        if c.get("subclass_of"):
            parent = strip_key(c["subclass_of"]["key"])
            if parent in subs:
                fail(f"class {parent} has more than one subclass")
            subs[parent] = c
    classes = [convert_class(c, subs[strip_key(c["key"])], index) for c in base]
    multiclass_slots, multiclass_text = convert_multiclass_slots(source)

    data = {
        "meta": {
            "ruleset": "srd-5.2.1",
            "format": FORMAT,
            "source": f"Open5e API v2, document {DOCUMENT} (CC-BY-4.0)",
            "source_url": f"{OPEN5E}/v2/documents/{DOCUMENT}/",
            "license": LICENSE_KEY,
            "cross_check": f"5e-bits/5e-srd-api {bits_ref} packages/5e-database/src/2024/en",
            "retrieved": datetime.datetime.now(datetime.timezone.utc).date().isoformat(),
        },
        "abilities": ABILITIES,
        "skills": [{"key": k, "name": n, "ability": a} for k, n, a in SKILLS],
        "classes": classes,
        "conditions": convert_conditions(),
        "multiclass_spell_slots": multiclass_slots,
        "species": [convert_species(s) for s in source.open5e("species")],
        "backgrounds": [convert_background(b, index) for b in source.open5e("backgrounds")],
        "feats": [{
            "key": strip_key(f["key"]),
            "name": f["name"],
            "category": re.sub(r"\s+", "-", f["type"].strip().lower()),
        } for f in source.open5e("feats")],
        "items": items,
        "spells": convert_spells(source.open5e("spells", fields="key,name,level,school,classes")),
    }
    merge_species_51(data, source)
    for name in ("classes", "species", "backgrounds", "feats", "items", "spells"):
        data[name].sort(key=lambda r: r["key"])
    check_counts(data, len(armor_raw))

    class_keys = {c["key"] for c in classes}
    for s in data["spells"]:
        if not set(s["classes"]) <= class_keys:
            fail(f"spell {s['key']} names unknown classes {s['classes']}")

    if index.unmatched:
        print("Equipment names kept without an item key (review these):")
        for name in index.unmatched:
            print(f"  {name}")

    diffs = cross_check(data, source, bits_ref)
    diffs += cross_check_multiclass(data, source, bits_ref, multiclass_text)
    unexpected = [d for d in diffs if d not in ALLOWED_DIFFERENCES]
    for d in diffs:
        print(("  allowed: " if d in ALLOWED_DIFFERENCES else "  MISMATCH: ") + d)
    if unexpected:
        fail(f"{len(unexpected)} cross-check difference(s) with 5e-bits; see above")
    print(f"Cross-check with 5e-bits {bits_ref}: {len(diffs)} difference(s), all allowed.")
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--out", required=True, help="the JSON file to write")
    parser.add_argument("--cache", help="folder for the raw downloads")
    parser.add_argument("--offline", action="store_true", help="convert from --cache only")
    parser.add_argument("--bits-ref", default="main", help="5e-bits git ref for the cross-check")
    parser.add_argument("--add-species-51", metavar="FILE",
                        help="add or refresh the SRD 5.1 species in FILE, then stop")
    args = parser.parse_args()
    if args.add_species_51:
        try:
            path = Path(args.add_species_51)
            data = merge_species_51(json.loads(path.read_text(encoding="utf-8")),
                                    Source(args.cache, args.offline))
        except (ConversionError, OSError, ValueError, KeyError) as error:
            print(f"convert_srd: {error}", file=sys.stderr)
            return 1
        path.write_text(json.dumps(data, sort_keys=True, indent=1, ensure_ascii=False) + "\n",
                        encoding="utf-8", newline="\n")
        print(f"Updated {path}: {len(data['species'])} species.")
        return 0
    try:
        data = convert(Source(args.cache, args.offline), args.bits_ref)
    except (ConversionError, OSError, ValueError, KeyError) as error:
        print(f"convert_srd: {error}", file=sys.stderr)
        return 1
    text = json.dumps(data, sort_keys=True, indent=1, ensure_ascii=False) + "\n"
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(text, encoding="utf-8", newline="\n")
    print(f"Wrote {out} ({len(text.encode('utf-8'))} bytes).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
