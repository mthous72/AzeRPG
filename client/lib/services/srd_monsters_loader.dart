// Loads the bundled monster list for story encounters. See
// client/assets/srd/LICENSE.txt and CREDITS.md.
import 'dart:convert';

import 'package:flutter/services.dart';

import '../engine/engine.dart' show SrdMonster;

/// Reads `assets/srd/monsters.json` once and keeps the list.
class SrdMonstersLoader {
  SrdMonstersLoader({this._bundle});

  static final shared = SrdMonstersLoader();
  static const asset = 'assets/srd/monsters.json';

  final AssetBundle? _bundle;
  List<SrdMonster>? _monsters;

  /// The monsters. A failed load is not kept, so a later call tries again.
  Future<List<SrdMonster>> load() async => _monsters ??= [
    for (final monster
        in (jsonDecode(await (_bundle ?? rootBundle).loadString(asset))
                as Map<String, dynamic>)['monsters']
            as List)
      SrdMonster.fromJson(monster as Map<String, dynamic>),
  ];
}
