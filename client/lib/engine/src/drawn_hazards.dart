/// The hazards an encounter may bring (#1128), by terrain. AzeRPG's own
/// values. One strikes on the turn it is drawn: the engine rolls the save and
/// the harm before the narration, and it is then over.
library;

import 'hazards.dart';
import 'py_random.dart';

/// What each terrain may do: its name, as the player is shown it, what
/// happens, as the narrator is told it, and the ability of the save.
const terrainHazards = <String, List<(String, String, String)>>{
  'arctic': [
    ('Biting wind', 'a wind cold enough to kill tears across them', _con),
    ('Thin ice', 'the ice underfoot cracks and gives way', _dex),
    ('Snow slide', 'a shelf of snow breaks loose above them', _str),
  ],
  'coast': [
    ('Breaking wave', 'a great wave breaks over where they stand', _str),
    ('Crumbling edge', 'the ground at the water\'s edge falls away', _dex),
  ],
  'desert': [
    ('Crushing heat', 'the heat becomes more than a body can bear', _con),
    ('Sandstorm', 'a wall of driven sand strikes them', _con),
    ('Sliding dune', 'the sand gives way and pulls at them', _str),
  ],
  'forest': [
    ('Falling limb', 'a heavy dead limb breaks off overhead', _dex),
    ('Hidden hollow', 'the leaves underfoot cover a drop', _dex),
    ('Choking spores', 'something underfoot bursts in a cloud of spores', _con),
  ],
  'grassland': [
    ('Lightning', 'lightning strikes the open ground beside them', _dex),
    ('Grass fire', 'fire runs through the dry grass towards them', _dex),
  ],
  'hills': [
    ('Loose slope', 'the slope slides away underfoot', _dex),
    ('Rolling rocks', 'rocks come down the hillside at them', _dex),
  ],
  'mountain': [
    ('Rockfall', 'rocks break loose above and come down on them', _dex),
    ('Freezing gale', 'a freezing gale tries to tear them from the path', _str),
    ('Broken ledge', 'the ledge breaks under their weight', _dex),
  ],
  'ruins': [
    ('Falling masonry', 'old stonework breaks loose overhead', _dex),
    ('Rotten floor', 'the floor gives way underfoot', _dex),
    ('Old trap', 'a forgotten trap goes off, still working', _dex),
  ],
  'swamp': [
    ('Marsh gas', 'foul gas bubbles up and chokes them', _con),
    ('Sucking mud', 'the mud takes hold and drags them down', _str),
  ],
  'underground': [
    ('Falling stone', 'part of the roof comes down', _dex),
    ('Bad air', 'the air here is foul enough to kill', _con),
    ('Hidden drop', 'the floor ends where the dark hid it', _dex),
  ],
  'urban': [
    ('Runaway cart', 'a heavy cart breaks loose and bears down on them', _dex),
    ('Falling tiles', 'part of a roof slides off into the street', _dex),
  ],
  'water': [
    ('Strong current', 'a current takes hold and drags them under', _str),
    ('Sudden swell', 'a swell throws them against something hard', _str),
  ],
};

const _con = 'constitution';
const _dex = 'dexterity';
const _str = 'strength';

/// A hazard of [terrain] at [danger], or null when no terrain is known. Never
/// a deadly one: nothing the player did brought it, and nothing warned them.
Hazard? drawHazard(String? terrain, double danger, PyRandom random) {
  final fitting = terrainHazards[terrain];
  if (fitting == null) return null;
  final (name, what, ability) = fitting[random.randint(0, fitting.length - 1)];
  final (difficulty, severity) = switch (danger) {
    < -0.25 => ('easy', 'minor'),
    < 0.35 => ('moderate', 'minor'),
    _ => ('moderate', 'serious'),
  };
  // It is over at once, so it has no ID and is not kept.
  return Hazard(
    id: '',
    name: name,
    trigger: what,
    ability: ability,
    difficulty: difficulty,
    severity: severity,
  );
}
