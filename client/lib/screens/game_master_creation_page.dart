import 'dart:async';

import '../services/picked_file.dart';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show PlayStyle, RelationshipKind, maxCampaignNpcs, romanceProblem;
import '../services/campaigns/campaign_store.dart';
import '../services/characters/card_character_service.dart';
import '../services/characters/card_greetings.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_copies.dart';
import '../services/characters/character_import_service.dart';
import '../services/characters/character_library_service.dart';
import '../services/characters/lorebook_suggester.dart';
import '../services/json_coerce.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'character_setup_page.dart';
import 'widgets/draft_character_store.dart';
import 'widgets/messages.dart';
import '../services/campaigns/relationship_kind_service.dart';
import '../services/campaigns/relationship_pace_service.dart';
import '../services/starter_characters/starter_character_ids.dart';
import 'widgets/new_campaign_model.dart';
import 'widgets/relationship_kind_choice.dart';
import 'widgets/relationship_pace_choice.dart';
import 'widgets/picker_dialog.dart';
import 'widgets/play_style_choice.dart';

/// The fewest NPCs a story the player directs can start with (#781).
const minGameMasterNpcs = 2;

/// How a directed story opens (#781).
enum GameMasterOpening {
  /// The model writes the first scene.
  model,

  /// The model writes the first scene from a premise the player wrote.
  premise,

  /// A greeting of the first NPC's card, rewritten as the first scene.
  greeting,
}

/// The first choice of New campaign (#781): play a character, or direct a
/// story between NPCs as the game master. Shown in simple mode too.
class NewCampaignKindPage extends StatelessWidget {
  const NewCampaignKindPage({
    required this.play,
    required this.direct,
    super.key,
  });

  /// Opens the page that makes a campaign with a player character.
  final WidgetBuilder play;

  /// Opens the page that makes a story the player directs.
  final WidgetBuilder direct;

  void _choose(BuildContext context, WidgetBuilder page) => unawaited(
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: page)),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget choice(Key key, String title, String text, WidgetBuilder page) =>
        Card(
          child: ListTile(
            key: key,
            title: Text(title, style: theme.textTheme.titleMedium),
            subtitle: Text(text),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _choose(context, page),
          ),
        );
    return OpenBook.pages(
      title: 'New campaign',
      left: [
        Text('How do you want to play?', style: theme.textTheme.titleMedium),
        const SizedBox(height: StorybookSpacing.medium),
        choice(
          const Key('new-campaign-play'),
          'Play a character',
          'You play one character in the story. The narrator plays everyone '
              'else.',
          play,
        ),
      ],
      right: [
        choice(
          const Key('new-campaign-direct'),
          'Direct a story',
          'You are the game master. Choose the characters and direct what '
              'happens. You do not play a character.',
          direct,
        ),
      ],
    );
  }
}

/// Makes a game master story (#781): the player picks at least two NPC
/// cards, says how the story opens, and starts. There is no character of the
/// player's own. It plays Story (no dice) or D&D 5e (#784), the choice the
/// player's campaigns have, and is an adventure or a relationship (#783).
class GameMasterCreationPage extends StatefulWidget {
  const GameMasterCreationPage({
    required this.campaignStore,
    required this.onCreated,
    this.library,
    this.lorebookSuggester,
    this.cardCharacters,
    this.pickFile,
    this.models,
    this.relationshipKind,
    this.relationshipPace,
    super.key,
  });

  /// What kind of relationship it is (#1146); null leaves it out.
  final RelationshipKindService? relationshipKind;

  /// Saves the pace chosen for a relationship (#1050); null offers none.
  final RelationshipPaceService? relationshipPace;

  /// Must be a [GameMasterStoryStore] to create the story.
  final CampaignStore campaignStore;
  final ValueChanged<CampaignSummary> onCreated;

  /// The characters saved on this device: each NPC button offers the ones
  /// not already chosen, then a new card.
  final CharacterLibraryService? library;

  /// Passed to each card import.
  final LorebookSuggester? lorebookSuggester;

  /// Passed to each card import: saves the characters a card describes to
  /// the library (#785). Null hides it.
  final CardCharacterService? cardCharacters;

  /// Picks a card file for an import; the platform's picker by default.
  final Future<PickedFile?> Function()? pickFile;

  /// Offers a story model for this story (#1024). Null hides it.
  final NewCampaignModels? models;

  @override
  State<GameMasterCreationPage> createState() => _GameMasterCreationPageState();
}

class _GameMasterCreationPageState extends State<GameMasterCreationPage> {
  final _npcs = <SavedCharacter>[];

  /// The IDs of the NPCs edited here (#968): each is stored as this story's
  /// own copy at Start, and the saved character is never written.
  final _edited = <String>{};
  final _title = TextEditingController();
  final _premise = TextEditingController();

  /// The story model chosen for this story (#1024).
  late final _model = switch (widget.models) {
    final models? => NewCampaignModelChoice(models),
    null => null,
  };
  GameMasterOpening _opening = GameMasterOpening.model;
  int? _greeting;

  /// Whether the story follows the relationship between two of the NPCs
  /// (#783), and which two, by ID. A null ID is the default: the first two
  /// chosen.
  bool _relationship = false;
  String _pace = RelationshipPace.steady;
  String _kind = RelationshipKind.open;
  String _playStyle = PlayStyle.narrative;
  String? _firstId;
  String? _secondId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _model;
    _premise.addListener(_changed);
  }

  @override
  void dispose() {
    _model?.dispose();
    _title.dispose();
    _premise.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  SavedCharacter? _byId(String? id) =>
      _npcs.where((npc) => npc.id == id).firstOrNull;

  /// The first NPC of the relationship the story follows: the one chosen,
  /// else the first NPC. It leads the story, so its card opens it.
  SavedCharacter? get _pairFirst =>
      _byId(_firstId) ?? (_npcs.isEmpty ? null : _npcs.first);

  /// The second NPC of the relationship: the one chosen, else the first NPC
  /// that is not [_pairFirst]. Never the same as [_pairFirst].
  SavedCharacter? get _pairSecond {
    final first = _pairFirst;
    final chosen = _byId(_secondId);
    if (chosen != null && chosen.id != first?.id) return chosen;
    return _npcs.where((npc) => npc.id != first?.id).firstOrNull;
  }

  /// The NPC that leads the story and whose card greetings open it.
  SavedCharacter? get _lead => _relationship ? _pairFirst : _npcs.firstOrNull;

  void _pairChanged() {
    _greeting = null;
    if (_greetings.isEmpty && _opening == GameMasterOpening.greeting) {
      _opening = GameMasterOpening.model;
    }
  }

  /// The greetings of the leading NPC's card that are not blank, by index.
  List<int> get _greetings {
    final primary = _lead;
    if (primary == null) return const [];
    final all = cardGreetings(primary.json);
    return [
      for (var i = 0; i < all.length; i++)
        if (all[i].trim().isNotEmpty) i,
    ];
  }

  /// [index] of the leading NPC's card, with `{{user}}` filled by another
  /// chosen NPC's name: the other NPC of a relationship.
  String _greetingText(int index) {
    final lead = _lead!;
    final cards = cardGreetings(lead.json);
    final other = _relationship
        ? _pairSecond
        : _npcs.length > 1
        ? _npcs[1]
        : null;
    return fillGreetingMacros(
      cards[index],
      fromUser: false,
      userName: other?.name ?? 'someone',
      npcName: lead.name,
    );
  }

  /// Why the story cannot start yet, or null.
  String? get _problem {
    if (_npcs.length < minGameMasterNpcs) {
      final more = minGameMasterNpcs - _npcs.length;
      return 'Choose at least $minGameMasterNpcs NPCs: add $more more.';
    }
    if (_opening == GameMasterOpening.premise && _premise.text.trim().isEmpty) {
      return 'Write how the story opens, or choose another opening.';
    }
    return null;
  }

  String get _defaultTitle {
    final names = [for (final npc in _npcs) npc.name];
    return names.length <= 3
        ? names.join(' and ')
        : '${names.take(2).join(', ')} and ${names.length - 2} more';
  }

  /// The saved NPCs not already chosen, or null when there is no library or
  /// none to offer (the import opens at once).
  Future<Object?> _choose() async {
    final library = widget.library;
    if (library == null) return true;
    final List<LibraryCharacter> saved;
    try {
      saved = await library.list();
    } catch (_) {
      return mounted ? true : null;
    }
    if (!mounted) return null;
    final chosen = {for (final npc in _npcs) npc.id};
    // Each saved NPC once, and none that is a copy of one chosen (#974).
    final candidates = distinctCharacters(
      [
        for (final entry in saved)
          if (entry.character.json['role'] == CharacterRole.npc.wire &&
              !isUnnamedCharacter(jsonText(entry.character.json['name'])) &&
              !chosen.contains(entry.id))
            entry.character,
      ],
      (character) => character.json,
      taken: [for (final npc in _npcs) npc.json],
    );
    if (candidates.isEmpty) return true;
    return showDialog<Object>(
      context: context,
      builder: (context) => SearchablePickerDialog<SavedCharacter>(
        title: 'Choose an NPC',
        searchKey: const Key('saved-character-search'),
        searchLabel: 'Search saved NPCs',
        noMatchesText: 'No saved NPCs match the search.',
        note: const Text('Saved NPCs not already in this story.'),
        search: (query) {
          final needle = query.trim().toLowerCase();
          return [
            for (final candidate in candidates)
              if (needle.isEmpty ||
                  candidate.name.toLowerCase().contains(needle))
                candidate,
          ];
        },
        sectionOf: (candidate) => isStarterCharacterId(candidate.id)
            ? starterCharactersHeading
            : null,
        leadingRow: (context) => ListTile(
          key: const Key('saved-character-new'),
          title: const Text('Import a new card'),
          onTap: () => Navigator.of(context).pop(true),
        ),
        tileBuilder: (context, candidate) => ListTile(
          key: Key('saved-character-${candidate.id}'),
          title: Text(candidate.name),
          onTap: () => Navigator.of(context).pop(candidate),
        ),
      ),
    );
  }

  Future<void> _addNpc() async {
    final choice = await _choose();
    if (choice == null || !mounted) return;
    final npc = choice is SavedCharacter
        ? choice
        : await Navigator.of(context).push<SavedCharacter>(
            MaterialPageRoute(
              builder: (_) => CharacterSetupPage(
                campaignStore: widget.campaignStore,
                role: CharacterRole.npc,
                narrative: true,
                advancedFeatures: false,
                lorebookSuggester: widget.lorebookSuggester,
                cardCharacters: widget.cardCharacters,
                pickFile: widget.pickFile,
              ),
            ),
          );
    if (npc == null || !mounted) return;
    setState(() {
      final clash = _npcs.any(
        (other) =>
            other.id == npc.id ||
            other.name.trim().toLowerCase() == npc.name.trim().toLowerCase(),
      );
      if (clash) {
        _error = CharacterImportService.nameTaken(npc.name.trim());
      } else if (_npcs.length < maxCampaignNpcs) {
        _error = null;
        _npcs.add(npc);
        _greeting = null;
      }
    });
  }

  /// The story's own copies of the NPCs edited here.
  Map<String, Map<String, dynamic>> get _copies => {
    for (final npc in _npcs)
      if (_edited.contains(npc.id)) npc.id: npc.json,
  };

  /// Edits [current] in the full character editor (#968). Saving changes only
  /// this new story's card, kept here until Start; a name another chosen NPC
  /// has is refused.
  Future<void> _edit(SavedCharacter current) async {
    final name = current.name.trim();
    final edited = await Navigator.of(context).push<SavedCharacter>(
      MaterialPageRoute(
        builder: (_) => CharacterSetupPage(
          campaignStore: DraftCharacterStore(widget.campaignStore, current.id, (
            card,
          ) {
            final taken = SavedCharacter(card).name.trim().toLowerCase();
            final clash = _npcs.any(
              (other) =>
                  !identical(other, current) &&
                  other.name.trim().toLowerCase() == taken,
            );
            return clash
                ? CharacterImportService.nameTaken(
                    SavedCharacter(card).name.trim(),
                  )
                : null;
          }),
          role: CharacterRole.npc,
          roleLabel: 'NPC',
          lorebookSuggester: widget.lorebookSuggester,
          initial: current.json,
          narrative: true,
          title: name.isEmpty ? 'Edit NPC' : 'Edit $name',
          attachLabel: 'Save NPC',
        ),
      ),
    );
    if (edited == null || !mounted) return;
    setState(() {
      final index = _npcs.indexWhere((npc) => identical(npc, current));
      if (index >= 0) _npcs[index] = edited;
      _edited.add(edited.id);
      _error = null;
      _greeting = null;
      _pairChanged();
    });
  }

  void _remove(int index) => setState(() {
    _edited.remove(_npcs.removeAt(index).id);
    _error = null;
    _greeting = null;
    // The pair is the first two again, and none with fewer than two.
    _firstId = null;
    _secondId = null;
    if (_npcs.length < minGameMasterNpcs) _relationship = false;
    if (_greetings.isEmpty && _opening == GameMasterOpening.greeting) {
      _opening = GameMasterOpening.model;
    }
  });

  /// A choice of one NPC of the relationship: [value], from the NPCs other
  /// than [other].
  Widget _pairChoice(
    Key key,
    String label,
    SavedCharacter? value,
    SavedCharacter? other,
    ValueChanged<String> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: StorybookSpacing.small),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Expanded(
            flex: 2,
            child: DropdownButton<String>(
              key: key,
              isExpanded: true,
              value: value?.id,
              items: [
                for (final npc in _npcs)
                  if (npc.id != other?.id)
                    DropdownMenuItem(value: npc.id, child: Text(npc.name)),
              ],
              onChanged: _saving
                  ? null
                  : (id) {
                      if (id != null) setState(() => onChanged(id));
                    },
            ),
          ),
        ],
      ),
    );
  }

  /// Why the pair's relationship cannot be a romance, or null when it can.
  String? get _romanceProblem =>
      romanceProblem([_pairFirst?.json, _pairSecond?.json]);

  /// The kind chosen; open while a romance is chosen that may not be one.
  String get _playableKind =>
      _kind == RelationshipKind.romance && _romanceProblem != null
      ? RelationshipKind.open
      : _kind;

  Future<void> _start() async {
    final store = widget.campaignStore;
    if (store is! GameMasterStoryStore || _problem != null) return;
    if (_model?.validate() case final problem?) {
      setState(() => _error = problem);
      return;
    }
    final byCard = _opening == GameMasterOpening.greeting;
    final greetings = _greetings;
    final lead = _lead!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final typed = _title.text.trim();
      final campaign = await (store as GameMasterStoryStore)
          .createGameMasterStory(
            title: typed.isEmpty ? _defaultTitle : typed,
            premise: _opening == GameMasterOpening.premise ? _premise.text : '',
            primaryNpcId: lead.id,
            additionalNpcIds: [
              for (final npc in _npcs)
                if (npc.id != lead.id) npc.id,
            ],
            relationshipPartnerId: _relationship ? _pairSecond?.id : null,
            playStyle: _playStyle,
            openingGreeting: byCard && greetings.isNotEmpty
                ? (greetings.contains(_greeting) ? _greeting : greetings.first)
                : null,
            characterCopies: _copies,
          );
      if (!mounted) return;
      // Before the story opens, so its opening uses the model.
      await NewCampaignModelChoice.applyOrTell(context, _model, campaign.id);
      if (mounted && _relationship) {
        await saveKindOrTell(
          context,
          widget.relationshipKind,
          campaign.id,
          _playableKind,
        );
        if (!mounted) return;
        await savePaceOrTell(
          context,
          widget.relationshipPace,
          campaign.id,
          _pace,
        );
      }
      if (mounted) widget.onCreated(campaign);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = describeFailure('Could not create the story', error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final full = _npcs.length >= maxCampaignNpcs;
    final problem = _problem;
    final greetings = _greetings;
    final chosen = greetings.contains(_greeting)
        ? _greeting
        : greetings.firstOrNull;
    return OpenBook.pages(
      title: 'Direct a story',
      left: [
        Text(
          'Choose the characters. You are the game master: you direct the '
          'story and do not play one of them. The first NPC leads.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        Text('NPCs', style: theme.textTheme.titleMedium),
        for (final (index, npc) in _npcs.indexed)
          ListTile(
            key: Key('gm-npc-$index'),
            contentPadding: EdgeInsets.zero,
            title: Text(npc.name),
            subtitle: Text(
              _relationship
                  ? (npc.id == _pairFirst?.id || npc.id == _pairSecond?.id
                        ? 'In the relationship'
                        : 'Joins the cast')
                  : index == 0
                  ? 'Leads the story'
                  : 'Joins the cast',
            ),
            trailing: Wrap(
              spacing: StorybookSpacing.small,
              children: [
                TextButton(
                  key: Key('gm-npc-edit-$index'),
                  onPressed: _saving ? null : () => _edit(npc),
                  child: Text('Edit ${npc.name}'),
                ),
                TextButton(
                  key: Key('gm-npc-remove-$index'),
                  onPressed: _saving ? null : () => _remove(index),
                  child: Text('Remove ${npc.name}'),
                ),
              ],
            ),
          ),
        const SizedBox(height: StorybookSpacing.small),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            key: const Key('gm-add-npc'),
            onPressed: _saving || full ? null : _addNpc,
            child: Text(_npcs.isEmpty ? 'Add an NPC' : 'Add another NPC'),
          ),
        ),
        if (full)
          const Text(
            'A story can start with up to $maxCampaignNpcs NPCs.',
            key: Key('gm-npcs-full'),
          ),
        if (_npcs.length >= minGameMasterNpcs) ...[
          const SizedBox(height: StorybookSpacing.small),
          SwitchListTile(
            key: const Key('gm-relationship'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Follow a relationship'),
            subtitle: const Text(
              'The story is the arc of the relationship between two of '
              'the NPCs, not a quest.',
            ),
            value: _relationship,
            onChanged: _saving
                ? null
                : (on) => setState(() {
                    _relationship = on;
                    _pairChanged();
                  }),
          ),
          if (_relationship) ...[
            if (widget.relationshipKind != null)
              RelationshipKindChoice(
                value: _playableKind,
                romanceProblem: _romanceProblem,
                enabled: !_saving,
                onChanged: (kind) => setState(() => _kind = kind),
              ),
            if (widget.relationshipPace != null)
              RelationshipPaceChoice(
                value: _pace,
                enabled: !_saving,
                onChanged: (pace) => setState(() => _pace = pace),
              ),
            _pairChoice(
              const Key('gm-pair-first'),
              'First NPC',
              _pairFirst,
              _pairSecond,
              (id) {
                _firstId = id;
                _pairChanged();
              },
            ),
            _pairChoice(
              const Key('gm-pair-second'),
              'Second NPC',
              _pairSecond,
              _pairFirst,
              (id) {
                _secondId = id;
                _pairChanged();
              },
            ),
          ],
        ],
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          key: const Key('gm-title'),
          controller: _title,
          enabled: !_saving,
          decoration: InputDecoration(
            labelText: 'Title (optional)',
            hintText: _npcs.length >= 2 ? _defaultTitle : null,
          ),
        ),
        if (_model case final model?)
          NewCampaignModelSection(choice: model, enabled: !_saving),
      ],
      right: [
        Text('How the story opens', style: theme.textTheme.titleMedium),
        RadioGroup<GameMasterOpening>(
          groupValue: _opening,
          onChanged: (value) {
            if (!_saving && value != null) setState(() => _opening = value);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RadioListTile<GameMasterOpening>(
                key: Key('gm-opening-model'),
                contentPadding: EdgeInsets.zero,
                value: GameMasterOpening.model,
                title: Text('Let the model open'),
                subtitle: Text(
                  'It writes the first scene from the characters.',
                ),
              ),
              const RadioListTile<GameMasterOpening>(
                key: Key('gm-opening-premise'),
                contentPadding: EdgeInsets.zero,
                value: GameMasterOpening.premise,
                title: Text('Write the opening'),
                subtitle: Text('Say what the story begins with.'),
              ),
              if (greetings.isNotEmpty)
                const RadioListTile<GameMasterOpening>(
                  key: Key('gm-opening-greeting'),
                  contentPadding: EdgeInsets.zero,
                  value: GameMasterOpening.greeting,
                  title: Text('Use a card greeting'),
                  subtitle: Text("One of the leading NPC's greetings."),
                ),
            ],
          ),
        ),
        if (_opening == GameMasterOpening.premise)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.small),
            child: TextField(
              key: const Key('gm-premise'),
              controller: _premise,
              enabled: !_saving,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Opening',
                alignLabelWithHint: true,
              ),
            ),
          ),
        if (_opening == GameMasterOpening.greeting && _npcs.isNotEmpty)
          RadioGroup<int>(
            groupValue: chosen,
            onChanged: (value) {
              if (!_saving && value != null) setState(() => _greeting = value);
            },
            child: Column(
              children: [
                for (final index in greetings)
                  RadioListTile<int>(
                    key: Key('gm-greeting-$index'),
                    contentPadding: EdgeInsets.zero,
                    value: index,
                    title: Text(index == 0 ? 'Greeting' : 'Alternate $index'),
                    subtitle: Text(
                      _greetingText(index),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: StorybookSpacing.medium),
        PlayStyleChoice(
          value: _playStyle,
          enabled: !_saving,
          onChanged: (style) => setState(() => _playStyle = style),
        ),
        const SizedBox(height: StorybookSpacing.small),
        if (problem != null) Text(problem, key: const Key('gm-problem')),
        if (_error case final error?) ErrorText(error),
        FilledButton(
          key: const Key('gm-start'),
          onPressed: _saving || problem != null ? null : _start,
          child: Text(_saving ? 'Starting…' : 'Start the story'),
        ),
      ],
    );
  }
}
