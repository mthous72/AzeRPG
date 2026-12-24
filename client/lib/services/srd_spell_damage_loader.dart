// Loads the bundled list of damaging spells, for the attacks the engine rolls
// in a fight. See client/assets/srd/LICENSE.txt and CREDITS.md.
import 'dart:convert';

import 'package:flutter/services.dart';

import '../engine/engine.dart' show SpellDamage;

/// Reads `assets/srd/spell_damage.json` once and keeps the list.
class SrdSpellDamageLoader {
  SrdSpellDamageLoader({this._bundle});

  static final shared = SrdSpellDamageLoader();
  static const asset = 'assets/srd/spell_damage.json';

  final AssetBundle? _bundle;
  List<SpellDamage>? _spells;

  /// The spells. A failed load is not kept, so a later call tries again.
  Future<List<SpellDamage>> load() async => _spells ??= [
    for (final spell
        in (jsonDecode(await (_bundle ?? rootBundle).loadString(asset))
                as Map<String, dynamic>)['spells']
            as List)
      SpellDamage.fromJson(spell as Map<String, dynamic>),
  ];
}
