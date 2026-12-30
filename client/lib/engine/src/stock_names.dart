/// The names language models give nearly everyone, which this app asks them
/// not to invent (#1442).
///
/// A draft the player reviews (a character, campaign fill, an outline, an
/// opening) is asked for without them, and any that still comes back is
/// swapped for a spare name ([StockNameSwapper]). Narration is streamed, so
/// it is only asked ([stockNameNote]). A name already in use, such as a
/// character's or one the player wrote, is always allowed.
///
/// A device-only feature (ADR-009), so it has no parity fixtures.
library;

import 'py_random.dart';

/// The first names and other single names a model must not invent. To add
/// one, add a line.
const stockFirstNames = <String>[
  'Marta',
  'Corvin',
  'Corbin',
  'Mara',
  'Caelum',
  'Corvus',
  'Lysandra',
  'Nyx',
  'Isolde',
  'Kaela',
  'Kael',
  'Sylas',
  'Silas',
  'Bram',
  'Borin',
  'Lyra',
  'Lysa',
  'Vorlag',
  'Elara',
  'Thalric',
  'Vaelen',
  'Valerius',
  'Alaric',
  'Lissa',
  'Theron',
  'Nyxara',
  'Kaelen',
  'Caelen',
  'Aldric',
  'Maren',
];

/// The same for names used mostly as surnames, which a spare surname
/// replaces.
const stockSurnames = <String>['Hemlock', 'Heston', 'Voss', 'Vance'];

/// Every name a model must not invent.
const stockNames = <String>[...stockFirstNames, ...stockSurnames];

/// The names given in place of a stock one: real, plain, and most of them
/// used for any gender.
const spareFirstNames = <String>[
  'Adair', 'Amory', 'Arden', 'Aubrey', 'Bellamy', 'Blythe', 'Bryn', //
  'Carey', 'Cleo', 'Darcy', 'Ellery', 'Emlyn', 'Evren', 'Farrin', 'Gwyn',
  'Hollis', 'Ilya', 'Jory', 'Jules', 'Kit', 'Lindsay', 'Lorne', 'Marlow',
  'Merle', 'Nico', 'Noor', 'Odell', 'Perrin', 'Quincy', 'Remy', 'Rene',
  'Sandy', 'Shay', 'Tam', 'Tove', 'Vivian', 'Wynn', 'Yael', 'Yuri', 'Zuri',
];
const spareSurnames = <String>[
  'Bexley', 'Brannock', 'Ferrier', 'Garrick', 'Haskett', 'Inskip', //
  'Jessop', 'Kettering', 'Lorimer', 'Mabbott', 'Norcott', 'Ormsby',
  'Pellam', 'Quennell', 'Rusk', 'Tapley', 'Wexcombe', 'Yarwood',
];

/// Finds a stock name as a whole word in any case. A name may follow an
/// escaped line break, as in text that holds JSON.
final _stockName = RegExp(
  '(?:(?<=\\\\[nrt])|(?<![\\p{L}\\p{N}]))'
  '(?:${stockNames.join('|')})'
  '(?![\\p{L}\\p{N}])',
  caseSensitive: false,
  unicode: true,
);

final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// Whether [match] is written as a name: "Hemlock", not "hemlock".
bool _isName(String match) => match[0] != match[0].toLowerCase();

/// Every string in [json], a decoded JSON value. Keys are left out.
Iterable<String> _texts(Object? json) => switch (json) {
  final String text => [text],
  final Iterable<Object?> items => items.expand(_texts),
  final Map<Object?, Object?> map => map.values.expand(_texts),
  _ => const [],
};

/// The stock names, in lower case, that [source] holds in any case: those
/// already in use. [source] is a text, or a list or map of them.
Set<String> stockNamesIn(Object? source) => {
  for (final text in _texts(source))
    for (final match in _stockName.allMatches(text)) match[0]!.toLowerCase(),
};

/// The stock names, in lower case, that a model gave someone or something in
/// [written], without those [inUse] (see [stockNamesIn]).
Set<String> inventedStockNames(
  Object? written, {
  Set<String> inUse = const {},
}) => {
  for (final text in _texts(written))
    for (final match in _stockName.allMatches(text))
      if (_isName(match[0]!)) match[0]!.toLowerCase(),
}..removeAll(inUse);

String _rule(Set<String> inUse) {
  final names = [
    for (final name in stockNames)
      if (!inUse.contains(name.toLowerCase())) name,
  ];
  return names.isEmpty
      ? ''
      : 'When someone or something new needs a name, never use any of these, '
            'as a first name, a surname or part of a longer name: '
            '${names.join(', ')}. Do not use a near copy of one either. '
            'Choose a name that fits the person, the place and the setting, '
            'and not the first that comes to mind. '
            'Names already given stay as they are.';
}

/// The naming rule for the instructions of a request that writes a draft, or
/// '' when every stock name is [inUse].
String stockNameRule({Set<String> inUse = const {}}) => _rule(inUse);

/// The naming rule as a note after the player's action, or '' when every
/// stock name is [inUse]. It names no player: a game master story shares it.
String stockNameNote({Set<String> inUse = const {}}) {
  final rule = _rule(inUse);
  return rule.isEmpty
      ? ''
      : 'Note to the narrator about names, not part of the story. $rule '
            'Never mention this note.';
}

/// [instructions] followed by the naming rule, for a draft written from
/// [source].
String withStockNameRule(String instructions, Object? source) {
  final rule = stockNameRule(inUse: stockNamesIn(source));
  return rule.isEmpty ? instructions : '$instructions\n\n$rule';
}

/// Swaps the stock names a model invented for spare ones. One swapper serves
/// one draft, so a name gets the same spare everywhere in it.
class StockNameSwapper {
  /// For a draft written from [source], whose names are in use. [seed] picks
  /// the spares; without one they differ each time.
  StockNameSwapper(Object? source, {int? seed})
    : _inUse = stockNamesIn(source),
      _taken = _wordsOf(source),
      _random = PyRandom(seed);

  final Set<String> _inUse;

  /// The words, in lower case, that no spare may repeat.
  final Set<String> _taken;
  final PyRandom _random;
  final _spares = <String, String>{};

  static Set<String> _wordsOf(Object? json) => {
    for (final text in _texts(json))
      for (final match in _word.allMatches(text)) match[0]!.toLowerCase(),
  };

  /// [json], a decoded JSON value, with every invented stock name in its
  /// strings swapped. Keys are never changed.
  Object? clean(Object? json) {
    if (inventedStockNames(json, inUse: _inUse).isEmpty) return json;
    _taken.addAll(_wordsOf(json));
    return _swap(json);
  }

  Object? _swap(Object? json) => switch (json) {
    final String text => text.replaceAllMapped(_stockName, (match) {
      final found = match[0]!;
      if (!_isName(found) || _inUse.contains(found.toLowerCase())) return found;
      final spare = _spares.putIfAbsent(found.toLowerCase(), () {
        return _pick(
          stockSurnames.any((name) => name.toLowerCase() == found.toLowerCase())
              ? spareSurnames
              : spareFirstNames,
        );
      });
      return found == found.toUpperCase() ? spare.toUpperCase() : spare;
    }),
    final List<Object?> items => [for (final item in items) _swap(item)],
    final Map<String, Object?> map => <String, dynamic>{
      for (final MapEntry(:key, :value) in map.entries) key: _swap(value),
    },
    _ => json,
  };

  String _pick(List<String> pool) {
    final free = [
      for (final name in pool)
        if (!_taken.contains(name.toLowerCase())) name,
    ];
    final from = free.isEmpty ? pool : free;
    final spare = from[_random.randint(0, from.length - 1)];
    _taken.add(spare.toLowerCase());
    return spare;
  }
}
