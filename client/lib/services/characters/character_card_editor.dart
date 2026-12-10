import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../json_coerce.dart';
import 'card_repair.dart';
import 'character_card.dart';

/// Which kind of value a [CardField] holds.
enum CardFieldKind { text, list, number }

/// A field of a character card the editor can change.
///
/// Number fields map to keys of the character's `mechanical` state, with the
/// ranges the backend's `MechanicalState` accepts.
enum CardField {
  name('Name', 'name'),
  description('Description', 'description'),
  aliases('Aliases', 'aliases', kind: CardFieldKind.list),
  goals('Goals', 'goals', kind: CardFieldKind.list),
  personality('Personality', 'personality', kind: CardFieldKind.list),
  background('Background', 'background', storyExtra: true),
  speechStyle('Speech style', 'speech_style', storyExtra: true),
  level('Level', 'level', kind: CardFieldKind.number, min: 1, max: 20),
  armorClass('Armor class', 'armor_class', kind: CardFieldKind.number, min: 0),
  hitPointsCurrent('Current hit points', 'hit_points_current',
      kind: CardFieldKind.number, min: 0),
  hitPointsMaximum('Maximum hit points', 'hit_points_maximum',
      kind: CardFieldKind.number, min: 0),
  proficiencyBonus('Proficiency bonus', 'proficiency_bonus',
      kind: CardFieldKind.number, min: 2, max: 6),
  speed('Speed', 'speed', kind: CardFieldKind.number, min: 0),
  hitDice('Hit dice', 'hit_dice'),
  strength('Strength', 'strength',
      kind: CardFieldKind.number, min: 1, max: 30, ability: true),
  dexterity('Dexterity', 'dexterity',
      kind: CardFieldKind.number, min: 1, max: 30, ability: true),
  constitution('Constitution', 'constitution',
      kind: CardFieldKind.number, min: 1, max: 30, ability: true),
  intelligence('Intelligence', 'intelligence',
      kind: CardFieldKind.number, min: 1, max: 30, ability: true),
  wisdom('Wisdom', 'wisdom',
      kind: CardFieldKind.number, min: 1, max: 30, ability: true),
  charisma('Charisma', 'charisma',
      kind: CardFieldKind.number, min: 1, max: 30, ability: true);

  const CardField(this.label, this.key,
      {this.kind = CardFieldKind.text,
      this.min,
      this.max,
      this.ability = false,
      this.storyExtra = false});

  /// The label shown to the player.
  final String label;

  /// The character key for a story field, or the `mechanical` key for a
  /// mechanics field.
  final String key;
  final CardFieldKind kind;
  final int? min;
  final int? max;

  /// One of the six ability scores, stored under `ability_scores`.
  final bool ability;

  /// A story field the engine's character has no place for, kept under the
  /// card's `extensions.story` and edited only in a narrative campaign.
  final bool storyExtra;

  /// Fields stored in the character's `mechanical` state.
  bool get isMechanical => index >= CardField.level.index;

  /// The diagnostic `field_path` this field answers to.
  String get path => isMechanical
      ? ability
          ? 'character.mechanical.ability_scores.$key'
          : 'character.mechanical.$key'
      : storyExtra
          ? 'character.extensions.story.$key'
          : 'character.$key';

  /// The longest story field kept, in characters.
  static const maxStoryLength = 2000;

  static const story = [name, description, aliases, goals, personality];

  /// The story fields kept in the card's extensions.
  static const storyExtras = [background, speechStyle];
  static const mechanics = [
    level,
    armorClass,
    hitPointsCurrent,
    hitPointsMaximum,
    proficiencyBonus,
    speed,
    hitDice,
  ];
  static const abilities = [
    strength,
    dexterity,
    constitution,
    intelligence,
    wisdom,
    charisma,
  ];

  /// The fields the editor shows: the story fields and, in a rules
  /// campaign, the mechanics; in a [narrative] one, the extra story fields
  /// instead.
  static List<CardField> editable({required bool narrative}) => narrative
      ? const [...story, ...storyExtras]
      : const [...story, ...mechanics, ...abilities];
}

/// Edits one character card for a campaign slot.
///
/// Keeps three versions of the card: the [original] as imported or
/// generated, the last [card] the player saved, and the unsaved draft in the
/// form. [undo] discards the draft, [reload] returns to the original, and
/// [save] checks the draft and, when it is valid, makes it the saved card.
///
/// With [narrative], for a campaign with no game mechanics, the editor
/// neither shows nor checks the card's mechanics, and keeps whatever
/// mechanics the card has exactly as they are, so the character still has
/// them in a rules campaign. It edits the extra story fields instead.
class CharacterCardEditor extends ChangeNotifier {
  CharacterCardEditor(
      {required CharacterCard card, required this.slot, this.narrative = false})
      : _original = _forSlot(card, slot),
        cardRole = _declaredRole(card) {
    _saved = _original;
    _loadDraft(_saved);
  }

  /// A new, blank character for [slot], for a player who types one in.
  factory CharacterCardEditor.blank(CharacterRole slot,
          {bool narrative = false}) =>
      CharacterCardEditor(
          card: CharacterCard(character: {
            'name': '',
            'role': slot.wire,
            'description': '',
          }),
          slot: slot,
          narrative: narrative);

  /// The slot the character is for. It sets the character's role (#326):
  /// a card made for another role, or one that did not say, takes it.
  final CharacterRole slot;

  /// The role the card named before it took [slot]'s, or null when it did
  /// not name one clearly. Shown when it differs from [slot].
  CharacterRole? cardRole;

  /// Whether the card was made for another role than [slot], or did not
  /// say which.
  bool get roleChanged => cardRole != slot;

  /// Whether the character is edited for a campaign with no game mechanics.
  final bool narrative;

  /// The fields this editor shows (see [CardField.editable]).
  List<CardField> get editable => CardField.editable(narrative: narrative);

  /// The saved card's diagnostics the player is shown: in a [narrative]
  /// editor, none about the mechanics, which the campaign does not use.
  List<CardDiagnostic> get diagnostics => [
        for (final diagnostic in _saved.diagnostics)
          if (!narrative || !diagnostic.isMechanical) diagnostic,
      ];

  CharacterCard _original;
  late CharacterCard _saved;
  final Map<CardField, String> _draft = {};
  final Set<CardField> _touched = {};
  bool _submitted = false;
  int _revision = 0;
  final List<CardRepairSuggestion> _suggestions = [];

  /// The card as it was imported, generated or first typed in.
  CharacterCard get original => _original;

  /// The last saved card, with the diagnostics its edits have not resolved.
  CharacterCard get card => _saved;

  /// Changes when the form must show new values, after [undo], [reload] or
  /// [replace]; the form uses it to reset its text fields.
  int get revision => _revision;

  /// The draft value of [field] as the player typed it.
  String text(CardField field) => _draft[field] ?? '';

  /// The draft value of every field.
  Map<CardField, String> get fields =>
      {for (final field in CardField.values) field: text(field)};

  /// The fixes a language model proposed that the player has neither used
  /// nor dismissed (see `CardRepairer`).
  List<CardRepairSuggestion> get suggestions => List.unmodifiable(_suggestions);

  /// Shows [suggestions] in place of any shown before.
  void suggest(List<CardRepairSuggestion> suggestions) {
    _suggestions
      ..clear()
      ..addAll(suggestions);
    notifyListeners();
  }

  /// Puts [suggestion]'s value in its field of the draft, where the player
  /// can still edit it before saving.
  void useSuggestion(CardRepairSuggestion suggestion) {
    if (!_suggestions.remove(suggestion)) return;
    _draft[suggestion.field] = suggestion.value;
    _touched.add(suggestion.field);
    // The form's fields show the new value.
    _revision++;
    notifyListeners();
  }

  /// Uses every suggestion still shown.
  void useAllSuggestions() {
    if (_suggestions.isEmpty) return;
    for (final suggestion in _suggestions) {
      _draft[suggestion.field] = suggestion.value;
      _touched.add(suggestion.field);
    }
    _suggestions.clear();
    _revision++;
    notifyListeners();
  }

  /// Stops showing [suggestion] and leaves its field as it is.
  void dismissSuggestion(CardRepairSuggestion suggestion) {
    if (_suggestions.remove(suggestion)) notifyListeners();
  }

  /// The character's role: always [slot]'s.
  CharacterRole get role => slot;

  void setText(CardField field, String value) {
    if (_draft[field] == value) return;
    _draft[field] = value;
    _touched.add(field);
    notifyListeners();
  }

  /// The draft differs from the saved card.
  bool get isDirty {
    final saved = _draftOf(_saved);
    return CardField.values.any((f) => text(f) != (saved.fields[f] ?? ''));
  }

  /// The draft differs from the original card in a field other than
  /// [except], so replacing the card would lose the player's work.
  bool hasEditsExcept(Set<CardField> except) {
    final original = _draftOf(_original).fields;
    return CardField.values
        .any((f) => !except.contains(f) && text(f) != (original[f] ?? ''));
  }

  /// The saved card differs from the original.
  bool get hasSavedEdits => !_sameJson(_saved.character, _original.character);

  /// Problems that stop the draft from being saved, by field.
  Map<CardField, String> get errors {
    final result = <CardField, String>{};
    final name = text(CardField.name).trim();
    if (isUnnamedCharacter(name)) {
      result[CardField.name] = 'Enter a character name.';
    } else if (name.length > 200) {
      result[CardField.name] = 'Use 200 characters or fewer.';
    }
    if (narrative) {
      // The mechanics are kept as they are, so none is checked.
      for (final field in CardField.storyExtras) {
        if (text(field).trim().length > CardField.maxStoryLength) {
          result[field] =
              'Use ${CardField.maxStoryLength} characters or fewer.';
        }
      }
      return result;
    }
    if (text(CardField.hitDice).trim().length > 50) {
      result[CardField.hitDice] = 'Use 50 characters or fewer.';
    }
    final numbers = <CardField, int>{};
    for (final field in [...CardField.mechanics, ...CardField.abilities]) {
      if (field.kind != CardFieldKind.number) continue;
      final raw = text(field).trim();
      if (raw.isEmpty) continue;
      final value = int.tryParse(raw);
      if (value == null) {
        result[field] = 'Enter a whole number.';
      } else if ((field.min != null && value < field.min!) ||
          (field.max != null && value > field.max!)) {
        result[field] = field.max == null
            ? 'Enter ${field.min} or more.'
            : 'Enter a number from ${field.min} to ${field.max}.';
      } else {
        numbers[field] = value;
      }
    }
    final current = numbers[CardField.hitPointsCurrent];
    final maximum = numbers[CardField.hitPointsMaximum];
    if (current != null && maximum != null && current > maximum) {
      result[CardField.hitPointsCurrent] =
          'Current hit points cannot exceed the maximum.';
    }
    final filled =
        CardField.abilities.where((f) => text(f).trim().isNotEmpty).toList();
    if (filled.isNotEmpty && filled.length < CardField.abilities.length) {
      for (final field in CardField.abilities) {
        if (text(field).trim().isEmpty) {
          result.putIfAbsent(field, () => 'Enter all six ability scores.');
        }
      }
    }
    return result;
  }

  /// Advice that does not stop saving, by field.
  Map<CardField, String> get warnings => {
        if (text(CardField.description).trim().isEmpty)
          CardField.description:
              'Add a description so the narrator can portray this character.',
        if (slot == CharacterRole.npc &&
            _list(text(CardField.goals), CardField.goals).isEmpty)
          CardField.goals: 'A primary NPC works best with at least one goal.',
      };

  /// The error to show under [field]: once it has been edited, or after a
  /// save was attempted.
  String? visibleError(CardField field) =>
      _submitted || _touched.contains(field) ? errors[field] : null;

  bool get isValid => errors.isEmpty;

  /// Saves the draft when it is valid and returns whether it did; otherwise
  /// shows every error.
  bool save() {
    if (!isValid) {
      _submitted = true;
      notifyListeners();
      return false;
    }
    final character = _characterFromDraft();
    // An imported card the player corrected is marked repaired; its source
    // details are kept. A typed-in character has no provenance to mark.
    if (_original.provenance case final provenance?
        when !_sameJson(character, _original.character)) {
      character['provenance'] = {...provenance, 'repair_status': 'repaired'};
    }
    final edited = CharacterCard.fromJson({
      ..._original.toJson(),
      'character': character,
    });
    _saved = CharacterCard.fromJson({
      ...edited.toJson(),
      'diagnostics': [
        for (final d in _original.diagnostics)
          if (!_resolves(d, character)) d.json,
      ],
    });
    _submitted = false;
    _touched.clear();
    _loadDraft(_saved);
    notifyListeners();
    return true;
  }

  /// Discards unsaved edits.
  void undo() {
    _loadDraft(_saved);
    _submitted = false;
    _touched.clear();
    notifyListeners();
  }

  /// Returns to the original card, discarding saved and unsaved edits.
  void reload() {
    _saved = _original;
    undo();
  }

  /// Starts again from a new [card], as after an import.
  void replace(CharacterCard card) {
    _original = _forSlot(card, slot);
    cardRole = _declaredRole(card);
    _suggestions.clear();
    reload();
  }

  void _loadDraft(CharacterCard card) {
    final draft = _draftOf(card);
    _draft
      ..clear()
      ..addAll(draft.fields);
    _revision++;
  }

  ({Map<CardField, String> fields}) _draftOf(CharacterCard card) {
    final character = card.character;
    final mechanical = jsonMap(character['mechanical']);
    final abilities = jsonMap(mechanical['ability_scores']);
    final story = jsonMap(jsonMap(character['extensions'])['story']);
    final name = card.name;
    return (
      fields: {
        CardField.name: name == unnamedCharacter ? '' : name,
        CardField.description: card.description,
        for (final field in [
          CardField.aliases,
          CardField.goals,
          CardField.personality
        ])
          field: jsonStrings(character[field.key])
              .join(field == CardField.aliases ? ', ' : '\n'),
        for (final field in CardField.mechanics)
          field: mechanical[field.key]?.toString() ?? '',
        for (final field in CardField.abilities)
          field: abilities[field.key]?.toString() ?? '',
        for (final field in CardField.storyExtras)
          field: switch (story[field.key]) {
            final String value => value,
            _ => '',
          },
      },
    );
  }

  Map<String, dynamic> _characterFromDraft() {
    final character = Map<String, dynamic>.from(_original.character)
      ..['name'] = text(CardField.name).trim()
      ..['role'] = slot.wire
      ..['description'] = text(CardField.description).trim();
    for (final field in [
      CardField.aliases,
      CardField.goals,
      CardField.personality
    ]) {
      character[field.key] = _list(text(field), field);
    }
    if (narrative) {
      _writeStory(character);
      // The card's mechanics are kept exactly as they are.
      return character;
    }
    final hadMechanics = character['mechanical'] is Map;
    final mechanical =
        Map<String, dynamic>.from(jsonMap(character['mechanical']));
    for (final field in CardField.mechanics) {
      final raw = text(field).trim();
      if (raw.isEmpty) {
        mechanical.remove(field.key);
      } else {
        mechanical[field.key] =
            field.kind == CardFieldKind.number ? int.parse(raw) : raw;
      }
    }
    if (CardField.abilities.every((f) => text(f).trim().isEmpty)) {
      mechanical.remove('ability_scores');
    } else {
      mechanical['ability_scores'] = {
        ...jsonMap(mechanical['ability_scores']),
        for (final field in CardField.abilities)
          field.key: int.parse(text(field).trim()),
      };
    }
    if (hadMechanics || mechanical.isNotEmpty) {
      character['mechanical'] = mechanical;
    }
    return character;
  }

  /// Puts the extra story fields in [character]'s `extensions.story`,
  /// leaving out the empty ones, and the rest of its extensions as they are.
  void _writeStory(Map<String, dynamic> character) {
    final hadExtensions = character['extensions'] is Map;
    final extensions =
        Map<String, dynamic>.from(jsonMap(character['extensions']));
    final story = Map<String, dynamic>.from(jsonMap(extensions['story']));
    for (final field in CardField.storyExtras) {
      final value = text(field).trim();
      if (value.isEmpty) {
        story.remove(field.key);
      } else {
        story[field.key] = value;
      }
    }
    if (story.isEmpty) {
      extensions.remove('story');
    } else {
      extensions['story'] = story;
    }
    if (hadExtensions || extensions.isNotEmpty) {
      character['extensions'] = extensions;
    }
  }

  /// Whether the saved [character] answers diagnostic [d] from the original.
  bool _resolves(CardDiagnostic d, Map<String, dynamic> character) {
    final path = d.fieldPath;
    if (path == null) return false;
    if (d.isAmbiguousRole) return true;
    if (d.kind == DiagnosticCode.missingRequiredField) {
      return switch (path) {
        'character.name' => true,
        'character.description' =>
          (character['description'] as String).isNotEmpty,
        'character.goals' => (character['goals'] as List).isNotEmpty,
        _ => false,
      };
    }
    // Any other finding about a field is answered once the player has
    // changed that field.
    final key = path.split('.').elementAtOrNull(1);
    return key != null && !_sameJson(character[key], _original.character[key]);
  }

  static List<String> _list(String text, CardField field) => [
        for (final item
            in text.split(field == CardField.aliases ? RegExp('[,\n]') : '\n'))
          if (item.trim().isNotEmpty) item.trim(),
      ];

  static bool _sameJson(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

  /// The role [card] names, or null when it is missing or unclear.
  static CharacterRole? _declaredRole(CharacterCard card) =>
      card.hasAmbiguousRole
          ? null
          : CharacterRole.values.where((r) => r.wire == card.role).firstOrNull;

  /// A copy of [card] with [slot]'s role. A diagnostic saying its role was
  /// unclear no longer applies.
  static CharacterCard _forSlot(CharacterCard card, CharacterRole slot) {
    final json = _copy(card).toJson();
    return CharacterCard.fromJson({
      ...json,
      'character': {...jsonMap(json['character']), 'role': slot.wire},
      'diagnostics': [
        for (final d in card.diagnostics)
          if (!d.isAmbiguousRole) d.json,
      ],
    });
  }

  static CharacterCard _copy(CharacterCard card) => CharacterCard.fromJson(
      jsonDecode(jsonEncode(card.toJson())) as Map<String, dynamic>);
}
