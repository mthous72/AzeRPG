import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/campaign_api_client.dart';
import '../services/local_randomizer.dart';
import '../services/openrouter_client.dart';
import '../services/secure_key_store.dart';

class CampaignCreationPage extends StatefulWidget {
  const CampaignCreationPage(
      {required this.apiClient, required this.onCreated, super.key});

  final CampaignApiClient apiClient;
  final ValueChanged<CampaignSummary> onCreated;

  @override
  State<CampaignCreationPage> createState() => _CampaignCreationPageState();
}

class _CampaignCreationPageState extends State<CampaignCreationPage> {
  final _title = TextEditingController();
  final _premise = TextEditingController();
  final Map<String, Map<String, dynamic>> _characters = {};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _premise.dispose();
    super.dispose();
  }

  Future<void> _setup(String role) async {
    final character = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
          builder: (_) =>
              CharacterSetupPage(api: widget.apiClient, role: role)),
    );
    if (character != null && mounted) {
      setState(() => _characters[role] = character);
    }
  }

  Future<void> _create() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Enter a campaign title.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final campaign = await widget.apiClient.createCampaign(
        title: _title.text.trim(),
        premise: _premise.text.trim(),
        userCharacterId: _characters['user']!['id'] as String,
        primaryNpcId: _characters['npc']!['id'] as String,
      );
      if (mounted) widget.onCreated(campaign);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Unable to create the campaign. Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New campaign')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Campaign title')),
          TextField(
              controller: _premise,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Premise')),
          for (final role in ['user', 'npc'])
            ListTile(
              title: Text(role == 'user' ? 'Player character' : 'Primary NPC'),
              subtitle: Text(_characters[role]?['name'] as String? ??
                  'Create or import a character'),
              trailing: OutlinedButton(
                  onPressed: _saving ? null : () => _setup(role),
                  child: Text(
                      _characters.containsKey(role) ? 'Change' : 'Set up')),
            ),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          FilledButton(
              onPressed: _saving || _characters.length != 2 ? null : _create,
              child: Text(_saving ? 'Creating…' : 'Create and play')),
        ]),
      );
}

class CharacterSetupPage extends StatefulWidget {
  const CharacterSetupPage(
      {required this.api, required this.role, this.pickFile, super.key});
  final CampaignApiClient api;
  final String role;
  final Future<PlatformFile?> Function()? pickFile;
  @override
  State<CharacterSetupPage> createState() => _CharacterSetupPageState();
}

class _CharacterSetupPageState extends State<CharacterSetupPage> {
  /// Matches the default `PngCardReader.maxFileBytes`; checked before the
  /// file is decoded.
  static const _maxCardFileBytes = 20 * 1024 * 1024;
  final _name = TextEditingController();
  final _description = TextEditingController();
  Map<String, dynamic>? _card;
  bool _busy = false;
  bool _roleConfirmed = false;
  String? _error;
  final _randomizer = LocalCharacterRandomizer();

  Future<void> _generateWithLlm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final client = OpenRouterClient(keyStore: FlutterSecureKeyStore());
    try {
      final raw = await client.generate(
        systemPrompt:
            'Return only valid JSON with name, description, aliases, goals, personality, and role. Role must be user or npc.',
        userMessage:
            'Create a ${widget.role} character from this concept: ${_description.text.trim()}',
      );
      final normalized = raw
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
      final generated = jsonDecode(normalized) as Map<String, dynamic>;
      generated['role'] = widget.role;
      generated['provenance'] = {
        'source_format': 'generated',
        'generator': 'openrouter_direct',
      };
      if (!mounted) return;
      setState(() {
        _card = {'character': generated, 'diagnostics': <dynamic>[]};
        _name.text = (generated['name'] ?? 'Generated character').toString();
        _description.text = (generated['description'] ?? '').toString();
        _roleConfirmed = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not generate a character. Configure an OpenRouter key or use the offline randomizer.');
      }
    } finally {
      client.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _randomize() {
    final draft = _randomizer.generate(
      seed: DateTime.now().millisecondsSinceEpoch,
      role: widget.role,
      concept: _description.text,
    );
    setState(() {
      _card = {'character': draft, 'diagnostics': <dynamic>[]};
      _name.text = draft['name'] as String;
      _description.text = draft['description'] as String;
      _roleConfirmed = true;
      _error = null;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    try {
      final PlatformFile? file;
      if (widget.pickFile != null) {
        file = await widget.pickFile!();
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json', 'md', 'markdown', 'png'],
          withData: true,
        );
        file = result?.files.single;
      }
      if (file == null) return;
      if (file.size > _maxCardFileBytes) {
        setState(() => _error =
            'This file is too large to be a character card (limit 20 MB).');
        return;
      }
      final bytes = file.bytes;
      if (bytes == null) throw const FormatException('Unable to read file');
      final extension = file.extension?.toLowerCase();
      final format = extension == 'png'
          ? 'png'
          : extension == 'json'
              ? 'json'
              : 'markdown';
      final content =
          format == 'png' ? base64Encode(bytes) : utf8.decode(bytes);
      setState(() {
        _busy = true;
        _error = null;
      });
      final card = await widget.api.previewCharacter(
          format: format, content: content, sourceName: file.name);
      if (!mounted) return;
      final character = card['character'] as Map<String, dynamic>;
      setState(() {
        _card = card;
        _roleConfirmed = false;
        _name.text = character['name'] as String;
        _description.text = character['description'] as String;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not import this file. Check the file and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyReview() async {
    if (_card == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await widget.api.repairCharacter(
        card: _card!,
        name: _name.text.trim(),
        description: _description.text.trim(),
      );
      if (mounted) setState(() => _card = updated);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not apply the reviewed changes. Check the name and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _name.text.trim() == 'Unnamed character') {
      setState(() => _error = 'Enter a character name.');
      return;
    }
    final character = _card == null
        ? <String, dynamic>{
            'name': _name.text.trim(),
            'role': widget.role,
            'description': _description.text.trim()
          }
        : Map<String, dynamic>.from(_card!['character'] as Map);
    if (_card != null &&
        (character['name'] != _name.text.trim() ||
            character['description'] != _description.text.trim())) {
      setState(() => _error = 'Apply the reviewed changes before attaching.');
      return;
    }
    final diagnostics = (_card?['diagnostics'] as List<dynamic>?) ?? [];
    final ambiguousRole = diagnostics.any((d) => d['code'] == 'ambiguous_role');
    if (ambiguousRole && _roleConfirmed) {
      character['role'] = widget.role;
    } else if (character['role'] != widget.role ||
        (ambiguousRole && !_roleConfirmed)) {
      setState(() => _error = ambiguousRole
          ? 'Confirm the character role before attaching.'
          : 'This card has a different role. Choose a matching card.');
      return;
    }
    if (diagnostics.any((d) =>
        d['severity'] == 'error' &&
        !(d['code'] == 'missing_required_field' &&
            d['field_path'] == 'character.name'))) {
      setState(() => _error =
          'Correct the errors in the source card and import it again.');
      return;
    }
    character['name'] = _name.text.trim();
    character['description'] = _description.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await widget.api
          .saveCharacter(character: character, expectedRole: widget.role);
      if (mounted) Navigator.of(context).pop(saved);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not save this character. Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final character = _card?['character'] as Map<String, dynamic>?;
    final provenance = character?['provenance'] as Map<String, dynamic>?;
    final diagnostics = (_card?['diagnostics'] as List<dynamic>?) ?? [];
    return Scaffold(
      appBar: AppBar(
          title:
              Text(widget.role == 'user' ? 'Player character' : 'Primary NPC')),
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
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
                onPressed: _busy ? null : _generateWithLlm,
                child: const Text('Generate with LLM')),
          ),
        ]),
        TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name')),
        TextField(
            controller: _description,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Description')),
        if (character != null) ...[
          OutlinedButton(
            onPressed: _busy ? null : _applyReview,
            child: const Text('Apply reviewed changes'),
          ),
          Text('Role: ${character['role']}'),
          if (diagnostics.any((d) => d['code'] == 'ambiguous_role'))
            CheckboxListTile(
              value: _roleConfirmed,
              title: Text(widget.role == 'user'
                  ? 'Use as player character'
                  : 'Use as primary NPC'),
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _roleConfirmed = value ?? false),
            ),
          Text(
              'Source: ${provenance?['source_format']} ${provenance?['source_name'] ?? ''}'),
          if (character['mechanical'] != null)
            Text('Mechanics: ${jsonEncode(character['mechanical'])}'),
          for (final diagnostic in diagnostics)
            Text('${diagnostic['severity']}: ${diagnostic['message']}'),
          if (diagnostics.isNotEmpty)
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
