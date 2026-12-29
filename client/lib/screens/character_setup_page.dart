import 'dart:async';
import 'dart:typed_data';

import '../services/picked_file.dart';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show EngineRules, MechanicalState, SrdRules, formatTimestamp;
import '../services/campaigns/campaign_cards.dart';
import '../services/campaigns/campaign_store.dart';
import '../services/card_import/card_link_importer.dart';
import '../services/card_import/lorebook_reader.dart';
import '../services/character_generator.dart';
import '../services/characters/card_sheet_hints.dart';
import '../services/characters/card_character_service.dart';
import '../services/characters/card_greetings.dart';
import '../services/characters/card_characters.dart';
import '../services/characters/card_facts.dart';
import '../services/characters/card_repair.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_card_editor.dart';
import '../services/characters/character_sheet_builder.dart';
import '../services/characters/whole_sheet.dart';
import '../services/characters/character_import_service.dart';
import '../services/characters/lorebook_review.dart';
import '../services/characters/lorebook_suggester.dart';
import '../services/characters/speech_style_writer.dart';
import '../services/json_coerce.dart';
import '../services/local_randomizer.dart';
import '../services/portraits/portrait_image.dart';
import '../services/portraits/portrait_ref.dart';
import '../services/srd_rules_loader.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'character_card_editor_view.dart';
import 'character_sheet_builder_page.dart';
import 'create_portrait_page.dart';
import 'widgets/cost_notices.dart';
import 'widgets/card_characters_review_dialog.dart';
import 'widgets/card_import_review.dart';
import 'widgets/card_link_dialog.dart';
import 'widgets/character_portrait.dart';
import 'widgets/discard_changes_dialog.dart';
import 'widgets/lorebook_review_dialog.dart';
import 'widgets/messages.dart';
import 'widgets/same_name_dialog.dart';
import 'widgets/confirm_dialog.dart';

/// Creates, imports or generates the character for one campaign slot, lets
/// the player edit it, and returns the saved character when it is attached.
/// With [initial], a saved character, it edits that one instead: saving
/// keeps its ID and goes to [campaignStore]. A campaign's editor passes a
/// `CampaignCopyStore` (#515), so saving changes only that campaign's copy
/// of the character, never the device's saved character.
///
/// With [advancedFeatures] off, a new character is import-only (#433): the
/// file picker opens at once, a usable card is shown in a short review with
/// "Use this character" and "Choose another", and a card that cannot be used
/// is explained in one sentence. Cancelling the picker leaves the choice of
/// a file or a link (#973). It still returns the saved character, or null
/// when the player leaves.
///
/// A picked card with a lorebook, or a Markdown `# Locations` section, is
/// followed by the review of its lorebook in both modes: each entry is a
/// place (#356), lore (#474) or skipped. The card details' Lorebook section
/// opens it again.
///
/// With [cardCharacters], a card imported here offers **Find characters in
/// this card** (#785): the people it describes are saved to the library as
/// characters of their own. Lorebook entries marked Character open that
/// review at once.
class CharacterSetupPage extends StatefulWidget {
  const CharacterSetupPage({
    required this.campaignStore,
    required this.role,
    this.pickFile,
    this.cardLinks,
    this.generator,
    this.initial,
    this.title,
    this.attachLabel = 'Attach character',
    this.repairer,
    this.narrative = false,
    this.roleLabel,
    this.rulesLoader,
    this.advancedFeatures = true,
    this.lorebookSuggester,
    this.cardCharacters,
    this.levelUp = false,
    this.engineRules = EngineRules.standard,
    this.pickPicture,
    this.currentScene,
    super.key,
  });

  /// What the character is doing now in the campaign's story, for a created
  /// portrait (#1395); null outside a campaign.
  final Future<String?> Function(Map<String, dynamic> character)? currentScene;

  /// Picks a picture for the portrait (#1365); the platform's picker when
  /// null.
  final Future<PickedFile?> Function()? pickPicture;
  final CampaignStore campaignStore;
  final CharacterRole role;
  final Future<PickedFile?> Function()? pickFile;

  /// Downloads a card from a pasted link (#973); a default one when null.
  final CardLinkImporter? cardLinks;

  /// The saved character to edit, or null for a new one.
  final Map<String, dynamic>? initial;

  /// The page title; the slot's name by default.
  final String? title;

  /// The label of the button that saves and returns the character.
  final String attachLabel;

  /// Writes a character from the description with a language model. Null
  /// hides "Generate with LLM", as in offline mode.
  final CharacterGenerator? generator;

  /// Proposes fixes for the card with a language model. Null hides
  /// "Suggest fixes", as in offline mode.
  final CardRepairer? repairer;

  /// For a campaign with no game mechanics: the editor hides and keeps the
  /// card's mechanics (see [CharacterCardEditor.narrative]).
  final bool narrative;

  /// What the character is, as shown; the role's label by default.
  final String? roleLabel;

  /// Loads the SRD 5.2.1 rules for the fifth edition sheet builder (#406)
  /// in a rules campaign; [SrdRulesLoader.shared] by default.
  final SrdRulesLoader? rulesLoader;

  /// Whether the advanced features are shown (#430, ADR-013). The full app
  /// by default. Off, a new character is import-only (#433): no
  /// generators, form or details, only a review of the picked card. Editing
  /// a saved character ([initial]) keeps the full editor either way.
  final bool advancedFeatures;

  /// Sorts an imported card's lorebook into places, lore and entries to
  /// skip with a language model (#356, #474). Null, as in offline mode,
  /// starts every entry as lore but a Markdown card's locations, which are
  /// places.
  final LorebookSuggester? lorebookSuggester;

  /// Saves the characters an imported card describes to the library (#785).
  /// Null hides **Find characters in this card** and the lorebook's
  /// Character choice.
  final CardCharacterService? cardCharacters;

  /// Opens the sheet builder at the next level as the page appears, for a
  /// level-up earned in play (#572). Ignored without a sheet.
  final bool levelUp;

  /// The campaign's rule switches, for the sheet builder (#873).
  final EngineRules engineRules;

  @override
  State<CharacterSetupPage> createState() => _CharacterSetupPageState();
}

/// A card to import: the file, and the name or link kept as its source.
typedef _CardSource = ({PickedFile file, String sourceName});

class _CharacterSetupPageState extends State<CharacterSetupPage> {
  late final CardLinkImporter _cardLinks =
      widget.cardLinks ?? CardLinkImporter();
  late final CharacterCardEditor _editor = switch (widget.initial) {
    final character? => CharacterCardEditor(
      card: CharacterCard(character: Map<String, dynamic>.from(character)),
      slot: widget.role,
      narrative: widget.narrative,
    ),
    null => CharacterCardEditor.blank(widget.role, narrative: widget.narrative),
  };
  bool _busy = false;

  /// What the page is busy with, read by screen readers; the default when
  /// null.
  String? _busyLabel;
  String? _error;
  final _randomizer = LocalCharacterRandomizer();

  /// The rules for the sheet builder, once loaded (rules campaigns only).
  SrdRules? _rules;
  String? _rulesError;

  /// A new character with Advanced features off: import only (#433).
  bool get _importOnly => !widget.advancedFeatures && widget.initial == null;

  /// Why the last picked card cannot be used, in import-only mode.
  ImportProblem? _problem;

  /// The picture of the last picked file when it is a usable PNG card, shown
  /// as its portrait in the review.
  Uint8List? _portrait;

  /// The new portrait (#1365), ready to keep: the picture of an imported PNG
  /// card, or one the player chose.
  Uint8List? _newPicture;

  /// Whether the saved character's portrait is taken away.
  bool _pictureRemoved = false;

  /// Whether the player chose or removed the portrait by hand, which a new
  /// draft without a picture keeps.
  bool _pictureByHand = false;

  /// The portrait the saved character keeps, or null.
  String? get _keptPortrait =>
      _pictureRemoved ? null : portraitIdOf(widget.initial);

  /// Whether a usable card is shown for review, in import-only mode.
  bool _reviewing = false;

  /// Whether a card was imported in this visit, which offers **Find
  /// characters in this card** (#785).
  bool _imported = false;

  @override
  void initState() {
    super.initState();
    if (_importOnly) {
      // The picker opens as the page appears, over the choice of a file or
      // a link.
      WidgetsBinding.instance.addPostFrameCallback((_) => _chooseCard());
    } else if (!widget.narrative) {
      unawaited(_loadRules());
    }
  }

  Future<void> _loadRules() async {
    try {
      final rules = await (widget.rulesLoader ?? SrdRulesLoader.shared).load();
      if (!mounted) return;
      setState(() => _rules = rules);
      _editor.rules = rules;
      if (widget.levelUp && _editor.sheet != null) {
        unawaited(_buildSheet(raise: true));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _rulesError = 'Could not load the SRD rules data.');
      }
    }
  }

  /// The card's own mechanics, or null when it has none that validate.
  MechanicalState? get _cardMechanics {
    try {
      final mechanical = _editor.card.character['mechanical'];
      if (mechanical is Map) return MechanicalState.validate(mechanical);
    } catch (_) {
      // A card's mechanics that do not validate seed nothing.
    }
    return null;
  }

  /// Makes the whole sheet from the card in one press, with no model
  /// (#1350). A sheet with something left to settle opens in the builder.
  void _sheetFromCard() {
    final rules = _rules;
    if (rules == null) return;
    final existing = _cardMechanics;
    final card = {
      ..._editor.card.character,
      'name': _editor.text(CardField.name).trim(),
      'description': _editor.text(CardField.description),
    };
    final builder = CharacterSheetBuilder(
      rules: rules,
      existing: existing,
      engineRules: widget.engineRules,
    );
    fillWholeSheet(
      builder,
      card: card,
      cardHints: readCardSheetHints(card, totalLevel: existing?.level),
    );
    if (builder.problems.isEmpty) {
      _editor.applySheet(builder.sheet);
    } else {
      context.showMessage('Finish the sheet in the builder.');
      unawaited(_buildSheet());
    }
    builder.dispose();
  }

  /// Opens the sheet builder and applies the sheet it returns.
  Future<void> _buildSheet({bool raise = false}) async {
    final rules = _rules;
    if (rules == null || !mounted) return;
    final existing = _cardMechanics;
    final sheet = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CharacterSheetBuilderPage(
          rules: rules,
          initial: _editor.sheet,
          existing: existing,
          cardHints: _editor.sheet == null
              ? readCardSheetHints(
                  _editor.card.character,
                  totalLevel: existing?.level,
                )
              : null,
          card: _editor.card.character,
          sheetSuggester: widget.cardCharacters?.sheetSuggester,
          raiseLevel: raise,
          engineRules: widget.engineRules,
        ),
      ),
    );
    if (sheet != null && mounted) _editor.applySheet(sheet);
  }

  /// Takes the picture of the card just imported (#1365) as the portrait: the
  /// PNG file's, or none, [png] null, when only one chosen by hand or the
  /// saved character's stays. A picture that cannot be used is left out; the
  /// card is imported all the same.
  Future<void> _takeCardPicture(Uint8List? png) async {
    final store = PortraitScope.maybeOf(context);
    if (store == null) return;
    Uint8List? picture;
    if (png != null) {
      try {
        final prepared = await preparePortrait(png);
        if (prepared != null) await store.ensureAllowed(prepared);
        picture = prepared;
      } on PortraitException catch (error) {
        if (mounted) {
          context.showMessage(
            'The card has no usable picture. ${error.message}',
          );
        }
      }
    }
    if (!mounted) return;
    setState(() {
      if (picture != null) {
        _newPicture = picture;
        _pictureRemoved = false;
        _pictureByHand = false;
      } else {
        _dropCardPicture();
      }
    });
  }

  /// Forgets the picture of a card the draft no longer comes from.
  void _dropCardPicture() {
    if (!_pictureByHand) _newPicture = null;
  }

  /// Lets the player choose the portrait from a file (#1365).
  Future<void> _choosePicture() async {
    final store = PortraitScope.maybeOf(context);
    setState(() {
      _busy = true;
      _busyLabel = 'Reading the picture';
      _error = null;
    });
    try {
      final file =
          await (widget.pickPicture?.call() ??
              pickFileWithData(
                allowedExtensions: ['png', 'jpg', 'jpeg', 'webp', 'gif'],
              ));
      if (file == null) return;
      if (file.size > PortraitLimits.maxFileBytes) {
        throw const PortraitException(
          'This picture is too large (limit 20 MB).',
        );
      }
      final bytes = file.bytes;
      final picture = bytes == null ? null : await preparePortrait(bytes);
      if (picture == null) {
        throw const PortraitException('This picture is blank.');
      }
      await store?.ensureAllowed(picture);
      if (!mounted) return;
      setState(() {
        _newPicture = picture;
        _pictureRemoved = false;
        _pictureByHand = true;
      });
    } on PortraitException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'This picture cannot be read.');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  /// Creates the portrait with an image model (#1395). Leaving the page
  /// changes nothing.
  Future<void> _createPicture(PortraitScope scope) async {
    final kept = _keptPortrait;
    final current =
        _newPicture ?? (kept == null ? null : await scope.store.read(kept));
    if (!mounted) return;
    final picture = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        builder: (_) => CreatePortraitPage(
          creator: scope.creator!,
          store: scope.store,
          character: _formCharacter,
          current: current,
          reports: scope.reports,
          currentScene: widget.currentScene,
        ),
      ),
    );
    if (picture == null || !mounted) return;
    setState(() {
      _newPicture = picture;
      _pictureRemoved = false;
      _pictureByHand = true;
      _error = null;
    });
  }

  void _removePicture() => setState(() {
    _newPicture = null;
    _pictureRemoved = true;
    _pictureByHand = true;
  });

  /// [character] with the portrait shown, kept on the device first (#1365).
  Future<Map<String, dynamic>> _withPicture(
    Map<String, dynamic> character,
  ) async {
    final picture = _newPicture;
    final store = PortraitScope.maybeOf(context);
    return withPortrait(
      character,
      picture == null || store == null
          ? _keptPortrait
          : await store.save(picture),
    );
  }

  /// The portrait and its buttons (#1365), or null where portraits are not
  /// kept.
  Widget? _portraitRow() {
    final scope = PortraitScope.scopeOf(context);
    if (scope == null) return null;
    final has = _newPicture != null || _keptPortrait != null;
    final name = _editor.text(CardField.name).trim();
    return Row(
      children: [
        CharacterPortrait(
          key: const Key('setup-portrait'),
          name: name.isEmpty ? widget.role.label : name,
          id: _keptPortrait,
          picture: _newPicture,
          size: 96,
        ),
        const SizedBox(width: StorybookSpacing.medium),
        Expanded(
          child: Wrap(
            spacing: StorybookSpacing.small,
            runSpacing: StorybookSpacing.small,
            children: [
              OutlinedButton(
                key: const Key('choose-portrait'),
                onPressed: _busy ? null : _choosePicture,
                child: Text(has ? 'Change portrait' : 'Choose portrait'),
              ),
              if (scope.creator != null)
                OutlinedButton(
                  key: const Key('create-portrait'),
                  onPressed: _busy ? null : () => _createPicture(scope),
                  child: const Text('Create portrait'),
                ),
              if (has)
                TextButton(
                  key: const Key('remove-portrait'),
                  onPressed: _busy ? null : _removePicture,
                  child: const Text('Remove portrait'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Starts editing [character]; a generated or randomized character has
  /// the requested role already.
  void _showDraft(Map<String, dynamic> character) {
    _editor.replace(
      CharacterCard(
        character: {
          ...character,
          'name': (character['name'] ?? 'Generated character').toString(),
        },
      ),
    );
    _error = null;
    _dropCardPicture();
    // A generated character is not a card to find characters in.
    _imported = false;
  }

  /// What the player has described so far, for the generators.
  String get _concept => _editor.text(CardField.description);

  /// The description the last Randomize generated, so pressing it again
  /// gives a new one instead of keeping it as if the player wrote it.
  String? _randomDescription;

  /// Asks before a new character replaces fields the player has edited.
  /// The description is kept or used by both generators, so it is not lost.
  Future<bool> _confirmReplace() async {
    if (!_editor.hasEditsExcept({CardField.description})) return true;
    final replace = await confirm(
      context,
      dialogKey: const ValueKey('replace-character'),
      title: 'Replace this character?',
      message:
          'A new character replaces the fields you have edited. '
          'Your description is kept.',
      confirmLabel: 'Replace',
      cancelLabel: 'Keep editing',
    );
    return replace && mounted;
  }

  /// Runs [action] with the page busy. If it throws, says that [failure]
  /// happened, with the reason or [hint]; see [describeFailure].
  Future<void> _busyWhile(
    Future<void> Function() action,
    String failure, {
    String hint = 'Try again.',
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() => _error = describeFailure(failure, error, hint: hint));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _generateWithLlm(CharacterGenerator generator) async {
    if (!await _confirmReplace()) return;
    await _busyWhile(
      () async {
        final generated = await generator.generate(
          role: widget.role.wire,
          concept: _concept,
        );
        if (mounted) setState(() => _showDraft(generated));
      },
      'Could not generate a character',
      // A missing key has its own message, from OpenRouterException; this
      // hint is only for errors that have nothing to do with the key (#389).
      hint: 'Try again, or use the offline randomizer.',
    );
  }

  /// Asks for fixes to the card as the form holds it, and shows them for
  /// the player to use or dismiss.
  Future<void> _suggestFixes(CardRepairer repairer) async {
    await _busyWhile(
      () async {
        final suggestions = await repairer.suggest(
          fields: _editor.fields,
          diagnostics: _editor.card.diagnostics,
          narrative: widget.narrative,
          warnings: _editor.warnings,
          slot: widget.role,
        );
        if (!mounted) return;
        _editor.suggest(suggestions);
        if (suggestions.isEmpty) {
          context.showMessage('No fixes to suggest.');
        }
      },
      'Could not suggest fixes',
      // The provider is chosen for character cards (#446) and resolved by
      // the repairer, so the hint cannot name it (#541).
      hint: 'Check your provider and its key, then try again.',
    );
  }

  /// The writer to offer a speech style with (#1033), or null when there is
  /// nothing to offer: the form shows Speech style, it is empty (an existing
  /// one is never replaced) and the card has example messages.
  SpeechStyleWriter? get _speechWriter {
    final Object? repairer = widget.repairer;
    return repairer is SpeechStyleWriter &&
            _editor.editable.contains(CardField.speechStyle) &&
            _editor.text(CardField.speechStyle).trim().isEmpty &&
            cardExampleDialogue(_editor.card.character).isNotEmpty
        ? repairer
        : null;
  }

  /// Fills the card's empty fields from the card itself (#1350).
  void _fillFromCard() {
    final found = _offerCardFacts({
      ..._editor.card.character,
      'name': _editor.text(CardField.name).trim(),
      'description': _editor.text(CardField.description),
    });
    found.forEach(_editor.useSuggestion);
    context.showMessage(
      found.isEmpty
          ? 'Nothing more to fill in.'
          : 'Filled in: ${found.map((s) => s.field.label).join(', ')}.',
    );
  }

  List<CardRepairSuggestion> _offerCardFacts(Map<String, dynamic> character) {
    final found = [
      for (final suggestion in cardFactSuggestions(character, _editor.fields))
        if (CardField.personal.contains(suggestion.field) ||
            _editor.editable.contains(suggestion.field))
          suggestion,
    ];
    found.forEach(_editor.offerSuggestion);
    return found;
  }

  /// The card with its name, description and age as the form holds them now.
  Map<String, dynamic> get _formCharacter {
    final card = _editor.card;
    final extensions = jsonMap(card.character['extensions']);
    return {
      ...card.character,
      'name': _editor.text(CardField.name).trim(),
      'description': _editor.text(CardField.description),
      'extensions': {
        ...extensions,
        'story': {
          ...jsonMap(extensions['story']),
          'age': _editor.text(CardField.age).trim(),
          'pronouns': _editor.text(CardField.pronouns).trim(),
        },
      },
    };
  }

  /// Asks for a speech style and offers it for the player to use or dismiss.
  Future<void> _writeSpeechStyle(SpeechStyleWriter writer) async {
    final card = _editor.card;
    final character = _formCharacter;
    if (!speechTextAllowed(cardExampleDialogue(character), character)) {
      setState(() => _error = speechStyleRefused);
      return;
    }
    await _busyWhile(
      () async {
        final style = await writer.writeSpeechStyle(character);
        // The page may show another card by now.
        if (!mounted || !identical(_editor.card, card)) return;
        if (!speechTextAllowed(style, character)) {
          setState(() => _error = speechStyleRefused);
          return;
        }
        _editor.offerSuggestion(
          CardRepairSuggestion(
            CardField.speechStyle,
            style,
            reason: 'Written from the example messages.',
          ),
        );
      },
      'Could not write a speech style',
      hint: 'Check your provider and its key, then try again.',
    );
  }

  /// Fills the card at random, keeping the description the player wrote.
  Future<void> _randomize() async {
    if (!await _confirmReplace() || !mounted) return;
    final written = _concept == _randomDescription ? '' : _concept;
    final draft = _randomizer.generate(
      seed: DateTime.now().millisecondsSinceEpoch,
      role: widget.role.wire,
      description: written,
    );
    setState(() {
      _showDraft(draft);
      _randomDescription = written.trim().isEmpty
          ? draft['description'] as String
          : null;
    });
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  Future<PickedFile?> _pickFile() async {
    if (widget.pickFile case final pick?) return pick();
    return pickFileWithData(
      allowedExtensions: ['json', 'md', 'markdown', 'png'],
    );
  }

  /// A picked file as a card to import, its name kept as the source.
  Future<_CardSource?> _pickSource() async {
    final file = await _pickFile();
    return file == null ? null : (file: file, sourceName: file.name);
  }

  /// The card at a link the player pastes (#973), its link kept as the
  /// source; null on Cancel. Throws a [CardLinkException] that says why a
  /// link gave no card.
  Future<_CardSource?> _linkSource() async {
    final link = await CardLinkDialog.show(context);
    if (link == null || !mounted) return null;
    if (!await confirmDownload(context) || !mounted) return null;
    setState(() {
      _busy = true;
      _busyLabel = 'Downloading the character card';
      _error = null;
    });
    try {
      final download = await _cardLinks.fetch(link);
      return (file: download.file, sourceName: download.link.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _import({bool fromLink = false}) async {
    const failure = 'Could not import this file. Check the file and try again.';
    final CardUpload upload;
    final String sourceName;
    final Uint8List bytes;
    try {
      final source = fromLink ? await _linkSource() : await _pickSource();
      if (source == null || !mounted) return;
      final file = source.file;
      if (file.size > CharacterImportService.maxCardFileBytes) {
        setState(() => _error = ImportProblem.tooLarge.message);
        return;
      }
      bytes =
          file.bytes ?? (throw const FormatException('Unable to read file'));
      upload = CharacterImportService.encode(bytes, extension: file.extension);
      sourceName = source.sourceName;
    } on CardLinkException catch (error) {
      if (mounted) setState(() => _error = error.message);
      return;
    } catch (_) {
      if (mounted) setState(() => _error = failure);
      return;
    }
    var imported = false;
    await _busyWhile(
      () async {
        final card = await widget.campaignStore.previewCharacter(
          format: upload.format,
          content: upload.content,
          sourceName: sourceName,
        );
        if (mounted) {
          _editor.replace(card);
          imported = true;
          _imported = true;
          await _takeCardPicture(upload.format == 'png' ? bytes : null);
        }
      },
      'Could not import this file',
      hint: 'Check the file and try again.',
    );
    if (imported && mounted) {
      _offerCardFacts(_editor.card.character);
      await _reviewLorebook(compact: false, suggest: true);
    }
  }

  /// The reviewable entries of the card's lorebook, or null when it has
  /// none.
  LorebookRead? get _lorebook {
    final read = lorebookOf(_editor.draftLorebookCharacter);
    return read == null || read.isEmpty ? null : read;
  }

  /// Shows the review of the card's lorebook (#356, #474) and keeps its
  /// result in the editor's draft; Skip keeps nothing. The entries start as
  /// a stored review has them, else, with [suggest] and a suggester, as one
  /// model request sorts them; otherwise, and when that request fails, as
  /// `StoredLorebookReview.defaultChoices` sets them: a Markdown card's
  /// locations are places, every other entry lore.
  Future<void> _reviewLorebook({
    required bool compact,
    bool suggest = false,
  }) async {
    final read = _lorebook;
    if (read == null) return;
    final entries = read.reviewable;
    final stored = _editor.lorebookReview;
    final notes = <String>[
      ?lorebookSkippedMessage(read),
      if (read.shortened > 0)
        '${read.shortened} lorebook '
            '${read.shortened == 1 ? 'entry was' : 'entries were'} '
            'shortened to fit.',
    ];
    Map<int, LorebookChoice> initial;
    if (stored != null) {
      initial = stored.choicesFor(read);
    } else if (read.shape != LorebookShape.markdown &&
        widget.lorebookSuggester != null &&
        suggest) {
      setState(() {
        _busy = true;
        _busyLabel = 'Sorting the lorebook';
        _error = null;
      });
      try {
        initial = await widget.lorebookSuggester!.suggest(
          entries,
          characterName: _editor.card.name,
          characters: widget.cardCharacters != null,
        );
      } catch (_) {
        initial = StoredLorebookReview.defaultChoices(read);
        notes.add('Could not sort the entries. Choose them yourself.');
      } finally {
        if (mounted) {
          setState(() {
            _busy = false;
            _busyLabel = null;
          });
        }
      }
    } else {
      initial = StoredLorebookReview.defaultChoices(read);
    }
    if (!mounted) return;
    final result = await showDialog<LorebookReview>(
      context: context,
      builder: (_) => LorebookReviewDialog(
        characterName: _editor.text(CardField.name).trim().isEmpty
            ? _editor.card.name
            : _editor.text(CardField.name).trim(),
        entries: entries,
        initial: initial,
        showAll: stored?.showAll ?? false,
        compact: compact,
        note: notes.isEmpty ? null : notes.join(' '),
        allowCharacters: widget.cardCharacters != null,
      ),
    );
    if (result == null || !mounted) return;
    _editor.applyLorebookReview(
      StoredLorebookReview.from(
        read,
        result,
        now: formatTimestamp(DateTime.now().toUtc()),
      ),
    );
    // The import-only review shows the lorebook line.
    if (_importOnly) setState(() {});
    // Entries marked Character open the characters' review at once, without
    // asking the model; the button asks it.
    final seeds = [
      for (final entry in entries)
        if (result.choices[entry.index] == LorebookChoice.character)
          characterFromLorebookEntry(entry),
    ];
    if (seeds.isNotEmpty && widget.cardCharacters != null) {
      await _findCharacters(seeds: seeds);
    }
  }

  /// Finds the characters the imported card describes and saves the ones
  /// the player keeps to the library (#785).
  Future<void> _findCharacters({
    List<ExtractedCharacter> seeds = const [],
  }) async {
    final service = widget.cardCharacters;
    if (service == null || !mounted) return;
    setState(() => _error = null);
    await findCardCharacters(
      context,
      service,
      Map<String, dynamic>.from(_editor.card.character),
      seeds: seeds,
      portrait: _portrait,
      onBusy: (busy) {
        if (!mounted) return;
        setState(() {
          _busy = busy;
          _busyLabel = busy ? 'Finding characters' : null;
        });
      },
    );
  }

  /// **Find characters in this card**, shown for a card imported in this
  /// visit when [CharacterSetupPage.cardCharacters] is given.
  Widget? get _findButton => widget.cardCharacters == null || !_imported
      ? null
      : OutlinedButton.icon(
          key: const Key('find-card-characters'),
          onPressed: _busy ? null : () => _findCharacters(),
          icon: const Icon(Icons.group_add_outlined),
          label: const Text('Find characters in this card'),
        );

  /// The import-only review's line about the places and lore kept, or null
  /// when the review keeps nothing.
  String? get _lorebookNote {
    final review = _editor.lorebookReview;
    if (review == null || review.isEmpty) return null;
    final placeCount = review.places.length;
    final loreCount = review.lore?.length ?? 0;
    final places = placeCount == 1 ? '1 place' : '$placeCount places';
    final lore = loreCount == 1 ? '1 lore entry' : '$loreCount lore entries';
    final kept = switch ((placeCount, loreCount)) {
      (_, 0) => places,
      (0, _) => lore,
      _ => '$places and $lore',
    };
    if (placeCount == 0) return '$kept from the lorebook.';
    return review.showAll
        ? '$kept from the lorebook. Places are shown from the start.'
        : '$kept from the lorebook. Places are hidden until the story '
              'reveals them.';
  }

  /// Picks a card and shows its review, or the one sentence that says why
  /// it cannot be used (import-only mode, #433). With [fromLink], the card
  /// comes from a pasted link (#973). A cancel keeps what is shown; on the
  /// first pick that is the choice of a file or a link.
  Future<void> _chooseCard({bool fromLink = false}) async {
    final _CardSource? source;
    try {
      source = fromLink ? await _linkSource() : await _pickSource();
    } on CardLinkException catch (error) {
      if (mounted) {
        setState(() {
          _problem = null;
          _reviewing = false;
          _portrait = null;
          _error = error.message;
        });
      }
      return;
    } catch (_) {
      if (mounted) _showProblem(ImportProblem.unreadable);
      return;
    }
    if (!mounted || source == null) return;
    final file = source.file;
    if (file.size > CharacterImportService.maxCardFileBytes) {
      _showProblem(ImportProblem.tooLarge);
      return;
    }
    final bytes = file.bytes;
    final CardUpload upload;
    try {
      if (bytes == null) throw const FormatException('Unable to read file');
      upload = CharacterImportService.encode(bytes, extension: file.extension);
    } catch (_) {
      _showProblem(ImportProblem.unreadable);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final CharacterCard card;
    try {
      card = await widget.campaignStore.previewCharacter(
        format: upload.format,
        content: upload.content,
        sourceName: source.sourceName,
      );
    } on UnsafeImportException catch (error) {
      if (mounted) {
        _showProblem(null);
        setState(() => _error = error.message);
      }
      return;
    } catch (_) {
      if (mounted) _showProblem(ImportProblem.unreadable);
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    _editor.replace(card);
    _imported = true;
    final problem = CharacterImportService.problemWith(
      card: _editor.card,
      role: widget.role,
      narrative: widget.narrative,
      valid: _editor.isValid,
    );
    final png = upload.format == 'png';
    final keeps = PortraitScope.maybeOf(context) != null;
    setState(() => _busy = true);
    await _takeCardPicture(problem == null && png ? bytes : null);
    if (!mounted) return;
    setState(() {
      _problem = problem;
      _reviewing = problem == null;
      _busy = false;
      // The kept copy, whose size was checked before it was decoded.
      _portrait = keeps
          ? _newPicture
          : problem == null && png
          ? bytes
          : null;
    });
    if (problem == null) await _reviewLorebook(compact: true, suggest: true);
  }

  /// Shows why the picked file cannot be used, in place of any review. Null
  /// only clears what is shown.
  void _showProblem(ImportProblem? problem) {
    setState(() {
      _problem = problem;
      _reviewing = false;
      _portrait = null;
      _error = null;
    });
  }

  /// Saves any edits, then attaches the character to the slot.
  Future<void> _attach() async {
    if ((_editor.isDirty || !_editor.isValid) && !_editor.save()) {
      setState(
        () => _error = 'Correct the highlighted fields before attaching.',
      );
      return;
    }
    switch (CharacterImportService.checkAttach(
      card: _editor.card,
      role: widget.role,
      narrative: widget.narrative,
    )) {
      case AttachBlocked(:final message):
        setState(() => _error = message);
      case AttachReady(:final character):
        final toSave = await _overwriteOrDuplicate(character);
        if (toSave == null || !mounted) return;
        if (widget.campaignStore case final CampaignCopyStore store) {
          store.greetingMoves = _editor.greetingMoves;
        }
        await _busyWhile(() async {
          final saved = await widget.campaignStore.saveCharacter(
            character: await _withPicture(toSave),
            expectedRole: widget.role.wire,
          );
          if (mounted) Navigator.of(context).pop(saved);
        }, 'Could not save this character');
    }
  }

  /// [character] as it is to be saved (#974): a character not yet saved
  /// whose name a saved one of its role has is saved over that one or as a
  /// duplicate, as the player chooses. Null when the player cancels, or the check fails
  /// and says why.
  Future<Map<String, dynamic>?> _overwriteOrDuplicate(
    Map<String, dynamic> character,
  ) async {
    final name = jsonText(character['name']).trim();
    final List<SameNamedCharacter> saved;
    try {
      saved = await widget.campaignStore.charactersNamed(
        name,
        widget.role.wire,
      );
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _error = describeFailure('Could not save this character', error),
        );
      }
      return null;
    }
    // Saving a saved character again is not a new one.
    if (saved.isEmpty ||
        saved.any((other) => other.character.id == character['id'])) {
      return character;
    }
    if (!mounted) return null;
    return switch (await askSameName(context, name: name, saved: saved)) {
      SameNameChoice.overwrite => {
        ...character,
        'id': saved.first.character.id,
      },
      SameNameChoice.duplicate => character,
      null => null,
    };
  }

  /// Asks before leaving with unsaved edits, with the shared dialog (#537).
  Future<void> _confirmLeave() async {
    final discard = await confirmDiscardChanges(context, 'this character');
    if (discard && mounted) {
      _editor.undo();
      Navigator.of(context).pop();
    }
  }

  /// The import-only step (#433): the review of a usable card, or why the
  /// card cannot be used, and only the buttons that go with it. Nothing is
  /// ever edited here, so leaving needs no confirmation.
  Widget _buildImportOnly(BuildContext context) {
    final error = _error;
    final problem = _problem;
    final chooseAnother = OutlinedButton(
      onPressed: _busy ? null : _chooseCard,
      child: Text(
        _reviewing || problem != null ? 'Choose another' : 'Choose a file',
      ),
    );
    final fromLink = OutlinedButton(
      key: const Key('import-from-link'),
      onPressed: _busy ? null : () => _chooseCard(fromLink: true),
      child: const Text('Import from link'),
    );
    return OpenBook.pages(
      title: widget.title ?? widget.role.label,
      left: [
        if (_reviewing)
          CardImportReview(
            name: _editor.card.name,
            description: _editor.card.description,
            portrait: _portrait,
            lorebookNote: _lorebookNote,
          )
        else if (problem != null)
          ErrorText(problem.message, key: const Key('import-problem'))
        else
          const Text(
            'Choose a JSON, PNG or Markdown character card, or import one '
            'from a link.',
          ),
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_busy)
            Padding(
              padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
              child: LinearProgressIndicator(
                semanticsLabel: _busyLabel ?? 'Reading the character card',
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
              child: ErrorText(error),
            ),
          Wrap(
            spacing: StorybookSpacing.small,
            runSpacing: StorybookSpacing.small,
            children: [
              if (_reviewing)
                FilledButton(
                  onPressed: _busy ? null : _attach,
                  child: const Text('Use this character'),
                ),
              chooseAnother,
              fromLink,
              if (_reviewing) ?_findButton,
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_importOnly) return _buildImportOnly(context);
    final error = _error;
    return ListenableBuilder(
      listenable: _editor,
      builder: (context, _) => PopScope(
        canPop: !_editor.isDirty && !_pictureByHand,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_confirmLeave());
        },
        child: OpenBook.pages(
          title: widget.title ?? widget.role.label,
          // The form on the left page; the card's details face it on the
          // right, and follow it on one page.
          left: [
            const Text(
              'Create a character below or import a JSON, Markdown, or PNG card.',
            ),
            const SizedBox(height: StorybookSpacing.small),
            Wrap(
              spacing: StorybookSpacing.small,
              runSpacing: StorybookSpacing.small,
              children: [
                OutlinedButton(
                  onPressed: _busy ? null : _import,
                  child: const Text('Import character card'),
                ),
                OutlinedButton(
                  key: const Key('import-from-link'),
                  onPressed: _busy ? null : () => _import(fromLink: true),
                  child: const Text('Import from link'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _randomize,
                  child: const Text('Randomize'),
                ),
                if (widget.generator case final generator?)
                  OutlinedButton(
                    onPressed: _busy ? null : () => _generateWithLlm(generator),
                    child: const Text('Generate with LLM'),
                  ),
                if (_editor.text(CardField.description).trim().isNotEmpty)
                  OutlinedButton(
                    key: const Key('fill-from-card'),
                    onPressed: _busy ? null : _fillFromCard,
                    child: const Text('Fill in from card'),
                  ),
                if (widget.repairer case final repairer?)
                  OutlinedButton(
                    key: const Key('suggest-fixes'),
                    onPressed: _busy ? null : () => _suggestFixes(repairer),
                    child: const Text('Suggest fixes'),
                  ),
                ?_findButton,
              ],
            ),
            if (_speechWriter case final writer?) ...[
              const SizedBox(height: StorybookSpacing.small),
              const Text(
                'This card has example messages. A speech style can be '
                'written from them: they are sent to your provider for '
                'character cards, and you choose whether to use the result.',
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  key: const Key('write-speech-style'),
                  onPressed: _busy ? null : () => _writeSpeechStyle(writer),
                  child: const Text('Write speech style from examples'),
                ),
              ),
            ],
            if (_rulesError case final message? when !widget.narrative)
              Padding(
                padding: const EdgeInsets.only(top: StorybookSpacing.small),
                child: ErrorText(message),
              ),
            if (_portraitRow() case final portrait?) ...[
              const SizedBox(height: StorybookSpacing.medium),
              portrait,
            ],
            CharacterCardEditorView.form(
              editor: _editor,
              enabled: !_busy,
              roleLabel: widget.roleLabel,
              onBuildSheet: widget.narrative || _rules == null
                  ? null
                  : _buildSheet,
              onSheetFromCard: widget.narrative || _rules == null
                  ? null
                  : _sheetFromCard,
            ),
            // Sets the details off from the form when they follow it on one
            // page.
            const SizedBox(height: StorybookSpacing.large),
          ],
          right: [
            CharacterCardEditorView.details(
              editor: _editor,
              onReviewLorebook: _lorebook == null || _busy
                  ? null
                  : () => _reviewLorebook(compact: false),
            ),
          ],
          // The error and the actions stay in view while the form scrolls.
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_busy)
                Padding(
                  padding: const EdgeInsets.only(
                    bottom: StorybookSpacing.small,
                  ),
                  child: LinearProgressIndicator(
                    semanticsLabel: _busyLabel ?? 'Working on the character',
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(
                    bottom: StorybookSpacing.small,
                  ),
                  child: ErrorText(error),
                ),
              Wrap(
                spacing: StorybookSpacing.small,
                runSpacing: StorybookSpacing.small,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : _attach,
                    child: Text(_busy ? 'Working…' : widget.attachLabel),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context).maybePop(),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
