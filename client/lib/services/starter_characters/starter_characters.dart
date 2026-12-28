/// The starter characters: ready-made cards written for AzeRPG, six for D&D
/// adventures and nine for relationship stories. Each ships as a Character
/// Card V3 file in `assets/starter_characters/`, is read by the ordinary card
/// importer, and becomes an ordinary saved character when the player adds it.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

import '../../engine/engine.dart'
    show Character, characterSheetOf, deriveSheet, sheetMechanical, SrdRules;
import '../card_import/local_card_parser.dart';
import '../characters/character_card.dart';
import '../local_database_api.dart';
import '../srd_rules_loader.dart';

/// Where the cards and their index are.
const starterCharactersFolder = 'assets/starter_characters';

/// One starter character: its card as the importer reads it, and the text
/// the picker shows.
class StarterCharacter {
  const StarterCharacter({
    required this.slug,
    required this.isAdventure,
    required this.summary,
    required this.card,
    required this._ids,
  });

  /// The card's file name without `.json`.
  final String slug;

  /// Written for a D&D adventure, with a full sheet; otherwise for a
  /// relationship story.
  final bool isAdventure;
  final String summary;

  /// The character as the importer gives it.
  final Map<String, dynamic> card;
  final Map<CharacterRole, String> _ids;

  String get name => card['name'] as String;

  /// The fixed library ID of this character as [role]. It has one for each
  /// role, as a campaign slot takes only characters of its own role.
  String idFor(CharacterRole role) => _ids[role]!;

  /// The row saved to the library for [role]. A sheet's numbers are worked
  /// out from [rules], as the sheet builder does.
  Map<String, dynamic> rowFor(CharacterRole role, SrdRules? rules) {
    final sheet = characterSheetOf(card);
    if (sheet != null && rules == null) {
      throw StateError('the SRD rules are not loaded');
    }
    return Character.validate({
      ...card,
      'id': idFor(role),
      'role': role.wire,
      if (sheet != null)
        'mechanical': sheetMechanical(deriveSheet(sheet, rules!), const {}),
    }).toJson();
  }
}

/// Reads the bundled cards and saves the chosen ones to the library.
class StarterCharacterLibrary {
  StarterCharacterLibrary(
    this._database, {
    AssetBundle? bundle,
    SrdRulesLoader? rules,
  }) : _bundle = bundle ?? rootBundle,
       _rules = rules ?? SrdRulesLoader.shared;

  final LocalDatabaseApi _database;
  final AssetBundle _bundle;
  final SrdRulesLoader _rules;
  Future<List<StarterCharacter>>? _characters;

  /// The characters, adventures first. A failed read is not kept, so a later
  /// call tries again.
  Future<List<StarterCharacter>> load() => _characters ??= _load().then(
    (characters) => characters,
    onError: (Object error, StackTrace stack) {
      _characters = null;
      Error.throwWithStackTrace(error, stack);
    },
  );

  Future<List<StarterCharacter>> _load() async {
    final index = jsonDecode(
      await _bundle.loadString('$starterCharactersFolder/index.json'),
    );
    final parser = LocalCardParser();
    return [
      for (final entry in (index as Map)['characters'] as List)
        await _read(Map<String, dynamic>.from(entry as Map), parser),
    ];
  }

  Future<StarterCharacter> _read(
    Map<String, dynamic> entry,
    LocalCardParser parser,
  ) async {
    final slug = entry['slug'] as String;
    final parsed = CharacterCard.fromJson(
      parser.parseJson(
        await _bundle.loadString('$starterCharactersFolder/$slug.json'),
        sourceName: '$slug.json',
      ),
    );
    if (parsed.diagnostics.any((d) => d.isError)) {
      throw FormatException('starter character $slug cannot be read');
    }
    return StarterCharacter(
      slug: slug,
      isAdventure: entry['kind'] == 'adventure',
      summary: entry['summary'] as String,
      card: parsed.character,
      ids: {
        CharacterRole.npc: entry['npc_id'] as String,
        CharacterRole.user: entry['player_id'] as String,
      },
    );
  }

  /// The library IDs of every starter character, in each role.
  Future<Set<String>> ids() async => {
    for (final character in await load())
      for (final role in CharacterRole.values) character.idFor(role),
  };

  /// The IDs of the starter characters already in the library.
  Future<Set<String>> added() async {
    final ids = await this.ids();
    return {
      for (final row in await _database.list('characters'))
        if (ids.contains(row['id'])) row['id'] as String,
    };
  }

  /// Saves [character] as [role]. One that is already there is left as it
  /// is, so the player's edits are never overwritten.
  Future<void> add(StarterCharacter character, CharacterRole role) async {
    final id = character.idFor(role);
    if (await _database.get('characters', id) != null) return;
    final rules = character.isAdventure ? await _rules.load() : null;
    await _database.put('characters', id, character.rowFor(role, rules));
  }
}
