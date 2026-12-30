import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../engine/engine.dart'
    show
        CharacterSheet,
        CoreTrait,
        GuardedTopic,
        SheetStats,
        SrdRules,
        characterSheetKey,
        characterSheetOf,
        checkSheet,
        coreTraitsKey,
        coreTraitsOf,
        cutText,
        deriveSheet,
        formatTimestamp,
        guardedTopicsKey,
        guardedTopicsOf,
        maxCoreTraitName,
        maxCoreTraitShows,
        maxCoreTraits,
        maxGuardedInstead,
        maxGuardedTopic,
        maxGuardedTopics,
        maxPronounsLength,
        sheetMechanical,
        withOverride;
import '../json_coerce.dart';
import 'card_greetings.dart';
import 'card_repair.dart';
import 'card_text.dart';
import 'character_card.dart';
import 'character_kind.dart';
import 'lorebook_review.dart';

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
  // Shown in every campaign, and not offered to card repair: a model must
  // not choose a character's age (#1049).
  age('Age', 'age', storyExtra: true),
  // Shown in every campaign, and not offered to card repair: a model must
  // not choose a character's pronouns (#1177).
  pronouns('Pronouns', 'pronouns', storyExtra: true),
  level('Level', 'level', kind: CardFieldKind.number, min: 1, max: 20),
  armorClass('Armor class', 'armor_class', kind: CardFieldKind.number, min: 0),
  hitPointsCurrent(
    'Current hit points',
    'hit_points_current',
    kind: CardFieldKind.number,
    min: 0,
  ),
  hitPointsMaximum(
    'Maximum hit points',
    'hit_points_maximum',
    kind: CardFieldKind.number,
    min: 0,
  ),
  proficiencyBonus(
    'Proficiency bonus',
    'proficiency_bonus',
    kind: CardFieldKind.number,
    min: 2,
    max: 6,
  ),
  speed('Speed', 'speed', kind: CardFieldKind.number, min: 0),
  hitDice('Hit dice', 'hit_dice'),
  strength(
    'Strength',
    'strength',
    kind: CardFieldKind.number,
    min: 1,
    max: 30,
    ability: true,
  ),
  dexterity(
    'Dexterity',
    'dexterity',
    kind: CardFieldKind.number,
    min: 1,
    max: 30,
    ability: true,
  ),
  constitution(
    'Constitution',
    'constitution',
    kind: CardFieldKind.number,
    min: 1,
    max: 30,
    ability: true,
  ),
  intelligence(
    'Intelligence',
    'intelligence',
    kind: CardFieldKind.number,
    min: 1,
    max: 30,
    ability: true,
  ),
  wisdom(
    'Wisdom',
    'wisdom',
    kind: CardFieldKind.number,
    min: 1,
    max: 30,
    ability: true,
  ),
  charisma(
    'Charisma',
    'charisma',
    kind: CardFieldKind.number,
    min: 1,
    max: 30,
    ability: true,
  );

  const CardField(
    this.label,
    this.key, {
    this.kind = CardFieldKind.text,
    this.min,
    this.max,
    this.ability = false,
    this.storyExtra = false,
  });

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
  /// card's `extensions.story`.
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

  /// The extra story fields every form shows, which a model never fills in.
  static const personal = [age, pronouns];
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

  /// The fields the editor shows: the story fields, the extra ones
  /// included, and, unless the campaign is [narrative], the mechanics.
  static List<CardField> editable({required bool narrative}) => narrative
      ? const [...story, ...storyExtras]
      : const [...story, ...storyExtras, ...mechanics, ...abilities];

  /// The fields card repair asks about and may fix. A rules campaign leaves
  /// out the extra story fields.
  static List<CardField> repairable({required bool narrative}) => narrative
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
///
/// In a rules campaign the card may carry a fifth edition character sheet
/// (#406, ADR-012) at `extensions.character_sheet`. The editor keeps a draft
/// of it beside the text fields ([sheet], [applySheet], [removeSheet]).
/// Saving writes the values derived from it into `mechanical`, and records
/// a changed armor class, maximum hit points or speed as an override of the
/// sheet. A narrative editor never loads, changes or checks a sheet, and a
/// card without one is saved exactly as before.
///
/// It also keeps a draft of the places the player chose from the card's
/// lorebook (#356, [lorebookReview]), saved at
/// `extensions.lorebook_review`. Choosing places does not mark an imported
/// card repaired.
class CharacterCardEditor extends ChangeNotifier {
  CharacterCardEditor({
    required CharacterCard card,
    required this.slot,
    this.narrative = false,
    this._rules,
    DateTime Function()? clock,
  }) : _original = _forSlot(card, slot),
       cardRole = _declaredRole(card),
       _clock = clock ?? (() => DateTime.now().toUtc()) {
    _saved = _original;
    _storedGreetings = cardGreetings(_original.character).length;
    _originalOrigins = [for (var i = 0; i < _storedGreetings; i++) i];
    _savedOrigins = _originalOrigins;
    _draftOrigins = List.of(_savedOrigins);
    _loadDraft(_saved);
  }

  /// A new, blank character for [slot], for a player who types one in.
  factory CharacterCardEditor.blank(
    CharacterRole slot, {
    bool narrative = false,
    SrdRules? rules,
    DateTime Function()? clock,
  }) => CharacterCardEditor(
    card: CharacterCard(
      character: {'name': '', 'role': slot.wire, 'description': ''},
    ),
    slot: slot,
    narrative: narrative,
    rules: rules,
    clock: clock,
  );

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
  SrdRules? _rules;
  final DateTime Function() _clock;
  CharacterSheet? _sheetDraft;

  /// The story type the player chose (#1367), or null to work it out.
  String? _kind;
  String? get kind => _kind;
  set kind(String? value) {
    if (_kind == value) return;
    _kind = value;
    notifyListeners();
  }

  /// The core traits in the draft (#1400), in order, at most
  /// [maxCoreTraits], each cut to its limits.
  List<CoreTrait> get coreTraits => List.unmodifiable(_coreTraits);
  List<CoreTrait> _coreTraits = const [];

  void addCoreTrait(CoreTrait trait) {
    if (_coreTraits.length < maxCoreTraits) {
      _setCoreTraits([..._coreTraits, _cutTrait(trait)]);
    }
  }

  void setCoreTrait(int index, CoreTrait trait) =>
      _setCoreTraits([..._coreTraits]..[index] = _cutTrait(trait));

  void removeCoreTrait(int index) =>
      _setCoreTraits([..._coreTraits]..removeAt(index));

  void swapCoreTraits(int a, int b) => _setCoreTraits(
    [..._coreTraits]
      ..[a] = _coreTraits[b]
      ..[b] = _coreTraits[a],
  );

  void _setCoreTraits(List<CoreTrait> traits) {
    _coreTraits = traits;
    notifyListeners();
  }

  static CoreTrait _cutTrait(CoreTrait trait) => (
    name: cutText(trait.name.trim(), maxCoreTraitName),
    shows: cutText(trait.shows.trim(), maxCoreTraitShows),
  );

  static List<CoreTrait> _traitsIn(CharacterCard card) => [
    for (final trait in coreTraitsOf(card.character)) _cutTrait(trait),
  ];

  /// The guarded topics in the draft (#1401), in order, at most
  /// [maxGuardedTopics], each cut to its limits.
  List<GuardedTopic> get guardedTopics => List.unmodifiable(_guardedTopics);
  List<GuardedTopic> _guardedTopics = const [];

  void addGuardedTopic(GuardedTopic topic) {
    if (_guardedTopics.length < maxGuardedTopics) {
      _setGuardedTopics([..._guardedTopics, _cutTopic(topic)]);
    }
  }

  void setGuardedTopic(int index, GuardedTopic topic) =>
      _setGuardedTopics([..._guardedTopics]..[index] = _cutTopic(topic));

  void removeGuardedTopic(int index) =>
      _setGuardedTopics([..._guardedTopics]..removeAt(index));

  void _setGuardedTopics(List<GuardedTopic> topics) {
    _guardedTopics = topics;
    notifyListeners();
  }

  static GuardedTopic _cutTopic(GuardedTopic topic) => (
    topic: cutText(topic.topic.trim(), maxGuardedTopic),
    instead: cutText(topic.instead.trim(), maxGuardedInstead),
    opens: topic.opens,
  );

  static List<GuardedTopic> _topicsIn(CharacterCard card) => [
    for (final topic in guardedTopicsOf(card.character)) _cutTopic(topic),
  ];

  StoredLorebookReview? _reviewDraft;

  late CardTextDraft _text;

  /// Where each greeting was in the card the editor opened with, or null for
  /// one that was not in it: as opened, as last saved and in the draft.
  late List<int?> _originalOrigins;
  late List<int?> _savedOrigins;
  late List<int?> _draftOrigins;
  late final int _storedGreetings;

  /// The greetings by position, the first message first.
  List<String> get greetings => _text.greetings;

  /// Where each greeting of the card the editor opened with is now, or null
  /// when it was deleted: what a campaign's chosen opening follows.
  Map<int, int?> get greetingMoves => {
    for (var i = 0; i < _storedGreetings; i++)
      i: _draftOrigins.contains(i) ? _draftOrigins.indexOf(i) : null,
  };

  void setGreeting(int index, String text) {
    _text.setGreeting(index, text);
    notifyListeners();
  }

  void addGreeting(String text) {
    _text.addGreeting(text);
    _draftOrigins.add(null);
    notifyListeners();
  }

  void removeGreeting(int index) {
    _text.removeGreeting(index);
    _draftOrigins.removeAt(index);
    // The last one deleted leaves an empty first message, a new one.
    if (_draftOrigins.isEmpty) _draftOrigins.add(null);
    notifyListeners();
  }

  void swapGreetings(int a, int b) {
    _text.swapGreetings(a, b);
    final held = _draftOrigins[a];
    _draftOrigins[a] = _draftOrigins[b];
    _draftOrigins[b] = held;
    notifyListeners();
  }

  String cardText(CardText field) => _text.text(field);

  void setCardText(CardText field, String value) {
    if (field == CardText.locations) {
      _changeLorebook(() => _text.setText(field, value));
    } else {
      _text.setText(field, value);
      notifyListeners();
    }
  }

  bool get canEditLorebook => _text.canEditLorebook;

  /// The draft's lorebook entries, as stored.
  List<Map<String, dynamic>> get lorebookEntries => _text.entries;

  void updateLorebookEntry(
    Map<String, dynamic> entry,
    LorebookEntryText value,
  ) => _changeLorebook(() => _text.updateEntry(entry, value));

  void addLorebookEntry(LorebookEntryText value) =>
      _changeLorebook(() => _text.addEntry(value));

  void removeLorebookEntry(Map<String, dynamic> entry) =>
      _changeLorebook(() => _text.removeEntry(entry));

  void _changeLorebook(void Function() change) {
    _reviewDraft = _text.changeLorebook(
      _reviewDraft,
      change,
      now: formatTimestamp(_clock()),
    );
    notifyListeners();
  }

  /// The saved character with the draft's lorebook, for its review.
  Map<String, dynamic> get draftLorebookCharacter {
    final character = Map<String, dynamic>.from(_saved.character);
    _text.applyTo(character);
    return character;
  }

  bool _textChangedFrom(CharacterCard card) =>
      !_sameJson(_text.values, CardTextDraft(card.character).values);

  /// The places chosen from the card's lorebook in the draft, or null when
  /// none were reviewed.
  StoredLorebookReview? get lorebookReview => _reviewDraft;

  /// Makes [review] the draft's lorebook review.
  void applyLorebookReview(StoredLorebookReview review) {
    _reviewDraft = review;
    notifyListeners();
  }

  /// Whether the draft's lorebook review differs from [card]'s.
  bool _reviewChangedFrom(CharacterCard card) => !_sameJson(
    _reviewDraft?.toJson(),
    StoredLorebookReview.of(card.character)?.toJson(),
  );

  /// The SRD rules a sheet is derived with, or null until they are loaded.
  /// Without them a sheet is kept on the card but not derived or checked.
  SrdRules? get rules => _rules;
  set rules(SrdRules? value) {
    if (identical(_rules, value)) return;
    _rules = value;
    notifyListeners();
  }

  /// The draft's character sheet, or null when it has none. Always null in
  /// a narrative editor, and for a card whose sheet does not validate (that
  /// value is kept on the card as it is).
  CharacterSheet? get sheet => _sheetDraft;

  /// The draft sheet's numbers, or null without a sheet, without [rules],
  /// or when the sheet cannot be derived.
  SheetStats? get sheetStats {
    final sheet = _sheetDraft;
    final rules = _rules;
    if (sheet == null || rules == null) return null;
    try {
      return deriveSheet(sheet, rules);
    } on Object {
      return null;
    }
  }

  /// Makes [sheet] the draft's sheet and fills the number fields with the
  /// values it gives (its overrides included). Needs [rules].
  void applySheet(CharacterSheet sheet) {
    final rules = _rules;
    if (narrative) throw StateError('a narrative character has no sheet');
    if (rules == null) throw StateError('the SRD rules are not loaded');
    final stats = deriveSheet(sheet, rules);
    _sheetDraft = sheet;
    final values = {
      CardField.level: '${stats.level}',
      CardField.armorClass: '${stats.armorClass}',
      CardField.hitPointsMaximum: '${stats.hitPointsMaximum}',
      CardField.proficiencyBonus: '${stats.proficiencyBonus}',
      CardField.speed: '${stats.speed}',
      CardField.hitDice: stats.hitDice,
      for (final field in CardField.abilities)
        field: '${stats.abilityScores.json[field.key]}',
    };
    final current = int.tryParse(text(CardField.hitPointsCurrent).trim());
    if (current == null || current > stats.hitPointsMaximum) {
      values[CardField.hitPointsCurrent] = '${stats.hitPointsMaximum}';
    }
    _draft.addAll(values);
    _touched.addAll(values.keys);
    _revision++;
    notifyListeners();
  }

  /// Removes the draft's sheet. The number fields keep their values, which
  /// are saved as plain values.
  void removeSheet() {
    if (_sheetDraft == null) return;
    _sheetDraft = null;
    _revision++;
    notifyListeners();
  }

  /// The fields a sheet sets, shown read-only while the draft has one:
  /// level, proficiency bonus, hit dice and the ability scores. They change
  /// through the sheet builder.
  bool isSheetDriven(CardField field) =>
      _sheetDraft != null &&
      (field == CardField.level ||
          field == CardField.proficiencyBonus ||
          field == CardField.hitDice ||
          field.ability);

  /// The problems with the draft sheet's choices under [rules], keyed
  /// `character_sheet.<n>`. Empty without a sheet or rules.
  Map<String, String> get sheetErrors {
    final sheet = _sheetDraft;
    final rules = _rules;
    if (sheet == null || rules == null) return const {};
    final problems = checkSheet(sheet, rules);
    return {
      for (var i = 0; i < problems.length; i++)
        '$characterSheetKey.$i': problems[i],
    };
  }

  /// Whether the draft's sheet differs from [card]'s.
  bool _sheetChangedFrom(CharacterCard card) =>
      !narrative &&
      !_sameJson(_sheetDraft?.json, characterSheetOf(card.character)?.json);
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
  Map<CardField, String> get fields => {
    for (final field in CardField.values) field: text(field),
  };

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

  /// Adds [suggestion] to those shown, in place of one for the same field.
  void offerSuggestion(CardRepairSuggestion suggestion) {
    _suggestions
      ..removeWhere((shown) => shown.field == suggestion.field)
      ..add(suggestion);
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
    return CardField.values.any((f) => text(f) != (saved.fields[f] ?? '')) ||
        _sheetChangedFrom(_saved) ||
        _kind != chosenKind(_saved.character) ||
        !listEquals(_coreTraits, _traitsIn(_saved)) ||
        !listEquals(_guardedTopics, _topicsIn(_saved)) ||
        _reviewChangedFrom(_saved) ||
        _textChangedFrom(_saved);
  }

  /// The draft differs from the original card in a field other than
  /// [except], so replacing the card would lose the player's work.
  bool hasEditsExcept(Set<CardField> except) {
    final original = _draftOf(_original).fields;
    return CardField.values.any(
          (f) => !except.contains(f) && text(f) != (original[f] ?? ''),
        ) ||
        _sheetChangedFrom(_original) ||
        _kind != chosenKind(_original.character) ||
        !listEquals(_coreTraits, _traitsIn(_original)) ||
        !listEquals(_guardedTopics, _topicsIn(_original)) ||
        _reviewChangedFrom(_original) ||
        _textChangedFrom(_original);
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
    final age = text(CardField.age).trim();
    if (age.isNotEmpty && int.tryParse(age) == null) {
      result[CardField.age] = 'Enter a whole number, or leave it blank.';
    }
    // A long value from the card does not stop the player saving.
    if (_storyChanged(CardField.pronouns) &&
        text(CardField.pronouns).trim().length > maxPronounsLength) {
      result[CardField.pronouns] =
          'Use $maxPronounsLength characters or fewer.';
    }
    for (final field in CardField.storyExtras) {
      // A rules campaign leaves a value it did not change as it is, so a
      // long one from the card does not stop the player saving.
      if ((narrative || _storyChanged(field)) &&
          text(field).trim().length > CardField.maxStoryLength) {
        result[field] = 'Use ${CardField.maxStoryLength} characters or fewer.';
      }
    }
    // The mechanics are kept as they are, so none is checked.
    if (narrative) return result;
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
    final filled = CardField.abilities
        .where((f) => text(f).trim().isNotEmpty)
        .toList();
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
      CardField.goals: 'A main NPC works best with at least one goal.',
  };

  /// The error to show under [field]: once it has been edited, or after a
  /// save was attempted.
  String? visibleError(CardField field) =>
      _submitted || _touched.contains(field) ? errors[field] : null;

  bool get isValid => errors.isEmpty && sheetErrors.isEmpty;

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
    // Choosing places from its lorebook does not change the card itself.
    if (_original.provenance case final provenance?
        when !_sameJson(
          _withoutReview(character),
          _withoutReview(_original.character),
        )) {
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
    _savedOrigins = List.of(_draftOrigins);
    _loadDraft(_saved);
    notifyListeners();
    return true;
  }

  /// Discards unsaved edits.
  void undo() {
    _loadDraft(_saved);
    _draftOrigins = List.of(_savedOrigins);
    _submitted = false;
    _touched.clear();
    notifyListeners();
  }

  /// Returns to the original card, discarding saved and unsaved edits.
  void reload() {
    _saved = _original;
    _savedOrigins = _originalOrigins;
    undo();
  }

  /// Starts again from a new [card], as after an import.
  void replace(CharacterCard card) {
    _original = _forSlot(card, slot);
    cardRole = _declaredRole(card);
    // None of another card's greetings came from the one opened.
    _originalOrigins = List<int?>.filled(
      cardGreetings(_original.character).length,
      null,
      growable: true,
    );
    _suggestions.clear();
    reload();
  }

  void _loadDraft(CharacterCard card) {
    final draft = _draftOf(card);
    _draft
      ..clear()
      ..addAll(draft.fields);
    _sheetDraft = narrative ? null : characterSheetOf(card.character);
    _kind = chosenKind(card.character);
    _coreTraits = _traitsIn(card);
    _guardedTopics = _topicsIn(card);
    _reviewDraft = StoredLorebookReview.of(card.character);
    _text = CardTextDraft(card.character);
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
          CardField.personality,
        ])
          field: jsonStrings(character[field.key])
              .join(field == CardField.aliases ? ', ' : '\n'),
        for (final field in CardField.mechanics)
          field: mechanical[field.key]?.toString() ?? '',
        for (final field in CardField.abilities)
          field: abilities[field.key]?.toString() ?? '',
        for (final field in [...CardField.storyExtras, ...CardField.personal])
          field: switch (story[field.key]) {
            final int value => '$value',
            final String value => value,
            _ => '',
          },
      },
    );
  }

  /// Whether the draft's [field] differs from the original card's.
  bool _storyChanged(CardField field) =>
      text(field) != (_draftOf(_original).fields[field] ?? '');

  Map<String, dynamic> _characterFromDraft() {
    final character = Map<String, dynamic>.from(_original.character)
      ..['name'] = text(CardField.name).trim()
      ..['role'] = slot.wire;
    // A field left alone keeps the card's own spacing and lines.
    bool write(CardField field) =>
        _storyChanged(field) || !character.containsKey(field.key);
    if (write(CardField.description)) {
      character['description'] = text(CardField.description).trim();
    }
    for (final field in [
      CardField.aliases,
      CardField.goals,
      CardField.personality,
    ]) {
      if (write(field)) character[field.key] = _list(text(field), field);
    }
    _writeReview(character);
    _writeKind(character);
    _writeCoreTraits(character);
    _writeGuardedTopics(character);
    _text.applyTo(character);
    // A rules campaign writes only the extra story fields the player
    // changed, so what the card holds in the others stays as it is.
    _writeStory(character, [
      for (final field in CardField.storyExtras)
        if (narrative || _storyChanged(field)) field,
      CardField.age,
      if (_storyChanged(CardField.pronouns)) CardField.pronouns,
    ]);
    if (narrative) {
      // The card's mechanics are kept exactly as they are.
      return character;
    }
    final sheet = _sheetDraft;
    final rules = _rules;
    if (sheet != null && rules != null) {
      _writeSheet(character, sheet, rules);
      return character;
    }
    if (sheet == null && characterSheetOf(character) != null) {
      // The player removed the sheet: its choices go, its numbers stay.
      _removeSheet(character);
    }
    final hadMechanics = character['mechanical'] is Map;
    final mechanical = Map<String, dynamic>.from(
      jsonMap(character['mechanical']),
    );
    for (final field in CardField.mechanics) {
      final raw = text(field).trim();
      if (raw.isEmpty) {
        mechanical.remove(field.key);
      } else {
        mechanical[field.key] = field.kind == CardFieldKind.number
            ? int.parse(raw)
            : raw;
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

  /// Writes [sheet] and the values derived from it into [character]. A
  /// changed armor class, maximum hit points or speed becomes an override
  /// of the sheet; a blank one, or the derived value, removes it.
  void _writeSheet(
    Map<String, dynamic> character,
    CharacterSheet sheet,
    SrdRules rules,
  ) {
    final now = formatTimestamp(_clock());
    var stats = deriveSheet(sheet, rules);
    for (final (field, stat) in const [
      (CardField.armorClass, 'armor_class'),
      (CardField.hitPointsMaximum, 'hit_points_maximum'),
      (CardField.speed, 'speed'),
    ]) {
      final derived = stats.derived[stat]!;
      final raw = text(field).trim();
      sheet = withOverride(
        sheet,
        stat,
        raw.isEmpty ? null : int.parse(raw),
        derived,
        now: now,
      );
    }
    stats = deriveSheet(sheet, rules);
    final mechanical = sheetMechanical(
      stats,
      Map.of(jsonMap(character['mechanical'])),
    );
    final current = int.tryParse(text(CardField.hitPointsCurrent).trim());
    final maximum = mechanical['hit_points_maximum'] as int;
    mechanical['hit_points_current'] = current == null || current > maximum
        ? maximum
        : current;
    character['mechanical'] = mechanical;
    character['extensions'] = {
      ...jsonMap(character['extensions']),
      characterSheetKey: sheet.toJson(),
    };
  }

  /// Deletes the sheet from [character]'s extensions, and the extensions
  /// when nothing else is left in them.
  void _removeSheet(Map<String, dynamic> character) {
    final extensions = Map<String, dynamic>.from(
      jsonMap(character['extensions']),
    )..remove(characterSheetKey);
    if (extensions.isEmpty) {
      character.remove('extensions');
    } else {
      character['extensions'] = extensions;
    }
  }

  /// Puts the chosen story type in [character]'s `extensions.story`, when
  /// the player changed it.
  void _writeKind(Map<String, dynamic> character) {
    if (_kind == chosenKind(character)) return;
    _putStory(character, characterKindKey, _kind);
  }

  /// Puts the core traits there, when the player changed them: otherwise
  /// what the card holds stays as it is.
  void _writeCoreTraits(Map<String, dynamic> character) {
    if (listEquals(_coreTraits, _traitsIn(_original))) return;
    _putStory(
      character,
      coreTraitsKey,
      _coreTraits.isEmpty
          ? null
          : [
              for (final trait in _coreTraits)
                {'name': trait.name, 'shows': trait.shows},
            ],
    );
  }

  /// Puts the guarded topics there, as [_writeCoreTraits] does.
  void _writeGuardedTopics(Map<String, dynamic> character) {
    if (listEquals(_guardedTopics, _topicsIn(_original))) return;
    _putStory(
      character,
      guardedTopicsKey,
      _guardedTopics.isEmpty
          ? null
          : [
              for (final (:topic, :instead, :opens) in _guardedTopics)
                {'topic': topic, 'instead': instead, 'opens': opens},
            ],
    );
  }

  /// Sets [key] in [character]'s `extensions.story`, or removes it when
  /// [value] is null.
  static void _putStory(
    Map<String, dynamic> character,
    String key,
    Object? value,
  ) {
    final extensions = Map<String, dynamic>.from(
      jsonMap(character['extensions']),
    );
    final story = Map<String, dynamic>.from(jsonMap(extensions['story']));
    if (value == null) {
      story.remove(key);
    } else {
      story[key] = value;
    }
    if (story.isEmpty) {
      extensions.remove('story');
    } else {
      extensions['story'] = story;
    }
    character['extensions'] = extensions;
  }

  /// Puts the extra story fields in [character]'s `extensions.story`,
  /// leaving out the empty ones, and the rest of its extensions as they are.
  void _writeStory(Map<String, dynamic> character, List<CardField> fields) {
    final hadExtensions = character['extensions'] is Map;
    final extensions = Map<String, dynamic>.from(
      jsonMap(character['extensions']),
    );
    final story = Map<String, dynamic>.from(jsonMap(extensions['story']));
    for (final field in fields) {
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

  /// Puts the draft's lorebook review in [character]'s extensions, or
  /// removes a stored one when the draft has none.
  void _writeReview(Map<String, dynamic> character) {
    final review = _reviewDraft;
    final extensions = jsonMap(character['extensions']);
    if (review == null) {
      if (!extensions.containsKey(lorebookReviewKey)) return;
      extensions.remove(lorebookReviewKey);
    } else {
      extensions[lorebookReviewKey] = review.toJson();
    }
    character['extensions'] = extensions;
  }

  /// [character] without its lorebook review, and without its extensions
  /// when nothing else is in them.
  static Map<String, dynamic> _withoutReview(Map<String, dynamic> character) {
    final extensions = jsonMap(character['extensions'])
      ..remove(lorebookReviewKey);
    return {
      for (final entry in character.entries)
        if (entry.key != 'extensions') entry.key: entry.value,
      if (extensions.isNotEmpty) 'extensions': extensions,
    };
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
    for (final item in text.split(
      field == CardField.aliases ? RegExp('[,\n]') : '\n',
    ))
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
    jsonDecode(jsonEncode(card.toJson())) as Map<String, dynamic>,
  );
}
