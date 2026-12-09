import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/campaign_api_client.dart';
import '../services/character_generator.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_import_service.dart';
import '../services/local_randomizer.dart';

/// Creates, imports or generates the character for one campaign slot, and
/// returns the saved character when it is attached.
class CharacterSetupPage extends StatefulWidget {
  const CharacterSetupPage(
      {required this.api,
      required this.role,
      this.pickFile,
      this.generator,
      super.key});
  final CampaignApiClient api;
  final CharacterRole role;
  final Future<PlatformFile?> Function()? pickFile;

  /// Writes a character from the description with a language model. Null
  /// hides "Generate with LLM", as in offline mode.
  final CharacterGenerator? generator;
  @override
  State<CharacterSetupPage> createState() => _CharacterSetupPageState();
}

class _CharacterSetupPageState extends State<CharacterSetupPage> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  CharacterCard? _card;
  bool _busy = false;
  bool _roleConfirmed = false;
  String? _error;
  final _randomizer = LocalCharacterRandomizer();

  /// Shows [character] for review; a generated or randomized character has
  /// the requested role already.
  void _showDraft(Map<String, dynamic> character) {
    _card = CharacterCard(character: character);
    _name.text = (character['name'] ?? 'Generated character').toString();
    _description.text = (character['description'] ?? '').toString();
    _roleConfirmed = true;
  }

  /// Runs [action] with the page busy, showing [failure] if it throws.
  Future<void> _busyWhile(
      Future<void> Function() action, String failure) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _error = failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _generateWithLlm(CharacterGenerator generator) => _busyWhile(
        () async {
          final generated = await generator.generate(
              role: widget.role.wire, concept: _description.text);
          if (mounted) setState(() => _showDraft(generated));
        },
        'Could not generate a character. Configure an OpenRouter key or use the offline randomizer.',
      );

  void _randomize() {
    final draft = _randomizer.generate(
      seed: DateTime.now().millisecondsSinceEpoch,
      role: widget.role.wire,
      concept: _description.text,
    );
    setState(() {
      _showDraft(draft);
      _error = null;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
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
      final card = CharacterCard.fromJson(await widget.api.previewCharacter(
          format: upload.format,
          content: upload.content,
          sourceName: sourceName));
      if (!mounted) return;
      setState(() {
        _card = card;
        _roleConfirmed = false;
        _name.text = card.name;
        _description.text = card.description;
      });
    }, failure);
  }

  Future<void> _applyReview() async {
    final card = _card;
    if (card == null) return;
    await _busyWhile(() async {
      final updated = await widget.api.repairCharacter(
        card: card.toJson(),
        name: _name.text.trim(),
        description: _description.text.trim(),
      );
      if (mounted) setState(() => _card = CharacterCard.fromJson(updated));
    }, 'Could not apply the reviewed changes. Check the name and try again.');
  }

  Future<void> _save() async {
    final check = CharacterImportService.checkAttach(
      card: _card,
      name: _name.text,
      description: _description.text,
      role: widget.role,
      roleConfirmed: _roleConfirmed,
    );
    switch (check) {
      case AttachBlocked(:final message):
        setState(() => _error = message);
      case AttachReady(:final character):
        await _busyWhile(() async {
          final saved = await widget.api.saveCharacter(
              character: character, expectedRole: widget.role.wire);
          if (mounted) Navigator.of(context).pop(saved);
        }, 'Could not save this character. Check your connection and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _card;
    final provenance = card?.provenance;
    return Scaffold(
      appBar: AppBar(title: Text(widget.role.label)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text(
            'Create a character below or import a JSON, Markdown, or PNG card.'),
        OutlinedButton(
            onPressed: _busy ? null : _import,
            child: const Text('Import character card')),
        Row(children: [
          Expanded(
            child: OutlinedButton(
                onPressed: _busy ? null : _randomize,
                child: const Text('Randomize')),
          ),
          if (widget.generator case final generator?) ...[
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                  onPressed: _busy ? null : () => _generateWithLlm(generator),
                  child: const Text('Generate with LLM')),
            ),
          ],
        ]),
        TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name')),
        TextField(
            controller: _description,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Description')),
        if (card != null) ...[
          OutlinedButton(
            onPressed: _busy ? null : _applyReview,
            child: const Text('Apply reviewed changes'),
          ),
          Text('Role: ${card.role}'),
          if (card.hasAmbiguousRole)
            CheckboxListTile(
              value: _roleConfirmed,
              title: Text(widget.role.confirmLabel),
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _roleConfirmed = value ?? false),
            ),
          Text(
              'Source: ${provenance?['source_format']} ${provenance?['source_name'] ?? ''}'),
          if (card.mechanical != null)
            Text('Mechanics: ${jsonEncode(card.mechanical)}'),
          for (final diagnostic in card.diagnostics)
            Text('${diagnostic.severity}: ${diagnostic.message}'),
          if (card.diagnostics.isNotEmpty)
            const Text(
                'Review the fields above before attaching this character.'),
        ],
        if (_error != null)
          Text(_error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Working…' : 'Attach character')),
      ]),
    );
  }
}
