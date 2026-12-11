import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show MechanicalState, SrdRules;
import '../services/campaigns/campaign_store.dart';
import '../services/character_generator.dart';
import '../services/characters/card_repair.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_card_editor.dart';
import '../services/characters/character_import_service.dart';
import '../services/local_randomizer.dart';
import '../services/srd_rules_loader.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'character_card_editor_view.dart';
import 'character_sheet_builder_page.dart';
import 'widgets/messages.dart';

/// Creates, imports or generates the character for one campaign slot, lets
/// the player edit it, and returns the saved character when it is attached.
/// With [initial], a saved character, it edits that one instead: saving
/// keeps its ID, so it changes the character wherever it is used.
class CharacterSetupPage extends StatefulWidget {
  const CharacterSetupPage(
      {required this.campaignStore,
      required this.role,
      this.pickFile,
      this.generator,
      this.initial,
      this.title,
      this.attachLabel = 'Attach character',
      this.repairer,
      this.narrative = false,
      this.roleLabel,
      this.rulesLoader,
      this.advancedFeatures = true,
      super.key});
  final CampaignStore campaignStore;
  final CharacterRole role;
  final Future<PlatformFile?> Function()? pickFile;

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
  /// by default. Simple mode passes false; the simple-mode tickets decide
  /// what it hides.
  final bool advancedFeatures;
  @override
  State<CharacterSetupPage> createState() => _CharacterSetupPageState();
}

class _CharacterSetupPageState extends State<CharacterSetupPage> {
  late final CharacterCardEditor _editor = switch (widget.initial) {
    final character? => CharacterCardEditor(
        card: CharacterCard(character: Map<String, dynamic>.from(character)),
        slot: widget.role,
        narrative: widget.narrative),
    null => CharacterCardEditor.blank(widget.role, narrative: widget.narrative),
  };
  bool _busy = false;
  String? _error;
  final _randomizer = LocalCharacterRandomizer();

  /// The rules for the sheet builder, once loaded (rules campaigns only).
  SrdRules? _rules;
  String? _rulesError;

  @override
  void initState() {
    super.initState();
    if (!widget.narrative) _loadRules();
  }

  Future<void> _loadRules() async {
    try {
      final rules = await (widget.rulesLoader ?? SrdRulesLoader.shared).load();
      if (!mounted) return;
      setState(() => _rules = rules);
      _editor.rules = rules;
    } catch (_) {
      if (mounted) {
        setState(() => _rulesError = 'Could not load the SRD rules data.');
      }
    }
  }

  /// Opens the sheet builder and applies the sheet it returns.
  Future<void> _buildSheet() async {
    final rules = _rules;
    if (rules == null) return;
    MechanicalState? existing;
    try {
      final mechanical = _editor.card.character['mechanical'];
      if (mechanical is Map) existing = MechanicalState.validate(mechanical);
    } catch (_) {
      // A card's mechanics that do not validate seed nothing.
    }
    final sheet = await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CharacterSheetBuilderPage(
          rules: rules, initial: _editor.sheet, existing: existing),
    ));
    if (sheet != null && mounted) _editor.applySheet(sheet);
  }

  /// Starts editing [character]; a generated or randomized character has
  /// the requested role already.
  void _showDraft(Map<String, dynamic> character) {
    _editor.replace(CharacterCard(character: {
      ...character,
      'name': (character['name'] ?? 'Generated character').toString(),
    }));
    _error = null;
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
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace this character?'),
        content: const Text(
            'A new character replaces the fields you have edited. Your description is kept.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep editing')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Replace')),
        ],
      ),
    );
    return (replace ?? false) && mounted;
  }

  /// Runs [action] with the page busy. If it throws, says that [failure]
  /// happened, with the reason or [hint]; see [describeFailure].
  Future<void> _busyWhile(Future<void> Function() action, String failure,
      {String hint = 'Try again.'}) async {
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
        final generated =
            await generator.generate(role: widget.role.wire, concept: _concept);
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
      hint: 'Check your OpenRouter key and try again.',
    );
  }

  /// Fills the card at random, keeping the description the player wrote.
  Future<void> _randomize() async {
    if (!await _confirmReplace()) return;
    final written = _concept == _randomDescription ? '' : _concept;
    final draft = _randomizer.generate(
      seed: DateTime.now().millisecondsSinceEpoch,
      role: widget.role.wire,
      description: written,
    );
    setState(() {
      _showDraft(draft);
      _randomDescription =
          written.trim().isEmpty ? draft['description'] as String : null;
    });
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  Future<PlatformFile?> _pickFile() async {
    if (widget.pickFile case final pick?) return pick();
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'md', 'markdown', 'png'],
      withData: true,
    );
    return result?.files.single;
  }

  Future<void> _import() async {
    const failure = 'Could not import this file. Check the file and try again.';
    final CardUpload upload;
    final String sourceName;
    try {
      final file = await _pickFile();
      if (file == null) return;
      if (file.size > CharacterImportService.maxCardFileBytes) {
        setState(() => _error =
            'This file is too large to be a character card (limit 20 MB).');
        return;
      }
      final bytes = file.bytes;
      if (bytes == null) throw const FormatException('Unable to read file');
      upload = CharacterImportService.encode(bytes, extension: file.extension);
      sourceName = file.name;
    } catch (_) {
      if (mounted) setState(() => _error = failure);
      return;
    }
    await _busyWhile(() async {
      final card = await widget.campaignStore.previewCharacter(
          format: upload.format,
          content: upload.content,
          sourceName: sourceName);
      if (mounted) _editor.replace(card);
    }, 'Could not import this file', hint: 'Check the file and try again.');
  }

  /// Saves any edits, then attaches the character to the slot.
  Future<void> _attach() async {
    if ((_editor.isDirty || !_editor.isValid) && !_editor.save()) {
      setState(
          () => _error = 'Correct the highlighted fields before attaching.');
      return;
    }
    switch (CharacterImportService.checkAttach(
        card: _editor.card, role: widget.role, narrative: widget.narrative)) {
      case AttachBlocked(:final message):
        setState(() => _error = message);
      case AttachReady(:final character):
        await _busyWhile(() async {
          final saved = await widget.campaignStore.saveCharacter(
              character: character, expectedRole: widget.role.wire);
          if (mounted) Navigator.of(context).pop(saved);
        }, 'Could not save this character');
    }
  }

  /// Asks before leaving with unsaved edits.
  Future<void> _confirmLeave() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        content:
            const Text('Your edits to this character have not been saved.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep editing')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Discard')),
        ],
      ),
    );
    if ((discard ?? false) && mounted) {
      _editor.undo();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return ListenableBuilder(
      listenable: _editor,
      builder: (context, _) => PopScope(
        canPop: !_editor.isDirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmLeave();
        },
        child: OpenBook.pages(
          title: widget.title ?? widget.role.label,
          // The form on the left page; the card's details face it on the
          // right, and follow it on one page.
          left: [
            const Text(
                'Create a character below or import a JSON, Markdown, or PNG card.'),
            const SizedBox(height: StorybookSpacing.small),
            Wrap(
                spacing: StorybookSpacing.small,
                runSpacing: StorybookSpacing.small,
                children: [
                  OutlinedButton(
                      onPressed: _busy ? null : _import,
                      child: const Text('Import character card')),
                  OutlinedButton(
                      onPressed: _busy ? null : _randomize,
                      child: const Text('Randomize')),
                  if (widget.generator case final generator?)
                    OutlinedButton(
                        onPressed:
                            _busy ? null : () => _generateWithLlm(generator),
                        child: const Text('Generate with LLM')),
                  if (widget.repairer case final repairer?)
                    OutlinedButton(
                        key: const Key('suggest-fixes'),
                        onPressed: _busy ? null : () => _suggestFixes(repairer),
                        child: const Text('Suggest fixes')),
                ]),
            if (_rulesError case final message? when !widget.narrative)
              Padding(
                padding: const EdgeInsets.only(top: StorybookSpacing.small),
                child: ErrorText(message),
              ),
            CharacterCardEditorView.form(
                editor: _editor,
                enabled: !_busy,
                roleLabel: widget.roleLabel,
                onBuildSheet:
                    widget.narrative || _rules == null ? null : _buildSheet),
            // Sets the details off from the form when they follow it on one
            // page.
            const SizedBox(height: StorybookSpacing.large),
          ],
          right: [CharacterCardEditorView.details(editor: _editor)],
          // The error and the actions stay in view while the form scrolls.
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: StorybookSpacing.small),
                  child: LinearProgressIndicator(
                      semanticsLabel: 'Working on the character'),
                ),
              if (error != null)
                Padding(
                  padding:
                      const EdgeInsets.only(bottom: StorybookSpacing.small),
                  child: ErrorText(error),
                ),
              Wrap(
                  spacing: StorybookSpacing.small,
                  runSpacing: StorybookSpacing.small,
                  children: [
                    FilledButton(
                        onPressed: _busy ? null : _attach,
                        child: Text(_busy ? 'Working…' : widget.attachLabel)),
                    TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        child: const Text('Cancel')),
                  ]),
            ],
          ),
        ),
      ),
    );
  }
}
