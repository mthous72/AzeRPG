import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../services/settings/read_aloud_settings_store.dart';
import '../../../services/speech/speech_engine.dart';
import '../../../services/speech/speech_server_profile.dart';
import '../../../services/speech/speech_service.dart';
import '../../../theme/storybook_theme.dart';
import 'speech_server_confirm.dart';

/// The speech server profile in the read-aloud settings (#815): name,
/// address, key, model and voice, the resolved destination, and optional
/// discovery of voices and models.
///
/// Model and voice are always typed by hand; discovery only fills them in
/// and never marks the profile as tested. Saving asks for confirmation of
/// the resolved address once. The key is saved to its own secure storage
/// entry, apart from every story provider's key.
class SpeechServerForm extends StatefulWidget {
  const SpeechServerForm({
    super.key,
    required this.speech,
    required this.settings,
    this.onDirtyChanged,
  });

  final SpeechService speech;
  final ReadAloudSettingsStore settings;

  /// Told when the typed values start or stop differing from the saved
  /// profile, so the dialog can ask for a save before Try it or closing.
  final ValueChanged<bool>? onDirtyChanged;

  @override
  State<SpeechServerForm> createState() => _SpeechServerFormState();
}

class _SpeechServerFormState extends State<SpeechServerForm> {
  late final TextEditingController _name;
  late final TextEditingController _url;
  late final TextEditingController _model;
  late final TextEditingController _voice;
  final _key = TextEditingController();

  bool _hasKey = false;
  bool _saving = false;
  bool _finding = false;
  String? _saveError;
  String? _discoveryError;
  List<String>? _voicesFound;
  List<String>? _modelsFound;

  SpeechServerProfile? get _saved => widget.settings.speechServer;

  bool _reportedDirty = false;

  /// Whether what is typed differs from the saved profile, or a new key is
  /// typed and not saved.
  bool get _dirty {
    if (_key.text.trim().isNotEmpty) return true;
    final saved = _saved;
    if (saved == null) {
      return [_url, _model, _voice].any((c) => c.text.trim().isNotEmpty);
    }
    final typed = _typed;
    return typed.name != saved.name ||
        typed.baseUrl != saved.baseUrl ||
        typed.model != saved.model ||
        typed.voice != saved.voice;
  }

  void _reportDirty(bool dirty) {
    if (dirty == _reportedDirty) return;
    _reportedDirty = dirty;
    final callback = widget.onDirtyChanged;
    WidgetsBinding.instance.addPostFrameCallback((_) => callback?.call(dirty));
  }

  @override
  void initState() {
    super.initState();
    final saved = _saved;
    _name = TextEditingController(text: saved?.name ?? '');
    _url = TextEditingController(text: saved?.baseUrl ?? '');
    _model = TextEditingController(text: saved?.model ?? '');
    _voice = TextEditingController(text: saved?.voice ?? '');
    for (final controller in [_name, _url, _model, _voice]) {
      controller.addListener(_changed);
    }
    unawaited(_checkKey());
  }

  @override
  void dispose() {
    _reportDirty(false);
    for (final controller in [_name, _url, _model, _voice, _key]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _checkKey() async {
    final has = await widget.speech.server?.hasKey() ?? false;
    if (mounted) setState(() => _hasKey = has);
  }

  SpeechServerProfile get _typed => SpeechServerProfile(
    name: _name.text.trim().isEmpty
        ? SpeechServerProfile.defaultName
        : _name.text.trim(),
    baseUrl: _url.text.trim(),
    model: _model.text.trim(),
    voice: _voice.text.trim(),
  );

  /// Whether the saved profile may be asked for its lists: confirmed, and
  /// the address in the form is the saved one, so a key is never sent to an
  /// address the player has not confirmed.
  bool get _canFind {
    final saved = _saved;
    if (saved == null || _finding) return false;
    return widget.settings.isServerConfirmed(saved) &&
        saved.destination == _typed.destination;
  }

  Future<void> _save() async {
    final profile = _typed;
    final problem =
        profile.address.error ??
        (profile.model.isEmpty
            ? 'Enter a model. Servers that ignore it accept any name.'
            : profile.voice.isEmpty
            ? 'Enter a voice.'
            : null);
    if (problem != null) {
      setState(() => _saveError = problem);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final key = _key.text.trim();
      if (key.isNotEmpty) {
        await widget.speech.server!.saveKey(key);
        _key.clear();
      }
      await widget.settings.saveSpeechServer(profile);
      if (!widget.settings.isServerConfirmed(profile)) {
        if (!mounted) return;
        final confirmed = await showSpeechServerConfirm(context, profile);
        if (!confirmed || !mounted) {
          if (mounted) setState(() => _saving = false);
          return;
        }
        await widget.settings.confirmServer(profile);
      }
      await widget.settings.selectServer();
      await _checkKey();
    } catch (_) {
      if (mounted) {
        setState(() => _saveError = 'The profile could not be saved.');
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _removeKey() async {
    try {
      await widget.speech.server!.removeKey();
    } catch (_) {
      // A key that cannot be deleted stays; the check below shows it.
    }
    await _checkKey();
  }

  Future<void> _find({required bool voices}) async {
    setState(() {
      _finding = true;
      _discoveryError = null;
    });
    try {
      if (voices) {
        final found = await widget.speech.serverVoices();
        if (!mounted) return;
        setState(() {
          _voicesFound = [for (final SpeechVoice voice in found) voice.name];
          if (found.isEmpty) {
            _discoveryError =
                'The server listed no voices. Type the voice name.';
          }
        });
      } else {
        final found = await widget.speech.serverModels();
        if (!mounted) return;
        setState(() {
          _modelsFound = found;
          if (found.isEmpty) {
            _discoveryError =
                'The server listed no models. Type the model name.';
          }
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _discoveryError =
            '${error is SpeechFailure ? error.userMessage : 'The server could '
                      'not be asked.'} '
            'You can still type the ${voices ? 'voice' : 'model'}.';
      });
    }
    if (mounted) setState(() => _finding = false);
  }

  Widget _picker(
    String label,
    List<String> items,
    TextEditingController target,
    Key key,
  ) => DropdownButton<String>(
    key: key,
    isExpanded: true,
    value: items.contains(target.text.trim()) ? target.text.trim() : null,
    hint: Text(label),
    onChanged: (value) {
      if (value != null) target.text = value;
    },
    items: [
      for (final item in items)
        DropdownMenuItem(
          value: item,
          child: Text(item, overflow: TextOverflow.ellipsis),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final dirty = _dirty;
    _reportDirty(dirty);
    final address = _typed.address;
    final saved = _saved;
    final notReady =
        widget.settings.serverSelected && !widget.settings.serverReady;
    final destination = address.base == null
        ? address.error!
        : 'Text will be sent to ${address.speechUri}';
    return Column(
      key: const Key('speech-server-form'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('speech-server-name'),
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: SpeechServerProfile.defaultName,
          ),
        ),
        TextField(
          key: const Key('speech-server-url'),
          controller: _url,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Server address',
            hintText: 'http://127.0.0.1:8880/v1',
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            destination,
            key: const Key('speech-server-destination'),
            style: address.base == null
                ? TextStyle(color: Theme.of(context).colorScheme.error)
                : null,
          ),
        ),
        if (address.isPlainHttpRemote)
          const Text(
            'Plain http: the text and key cross the network unencrypted. '
            'Android may refuse plain http.',
            key: Key('speech-server-http-warning'),
          ),
        TextField(
          key: const Key('speech-server-key'),
          controller: _key,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: 'Key (optional)',
            helperText: _hasKey
                ? 'A key is saved for this server. Type a new one to '
                      'replace it.'
                : 'Leave empty if the server needs none.',
          ),
        ),
        if (_hasKey)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('speech-server-remove-key'),
              onPressed: () => unawaited(_removeKey()),
              child: const Text('Remove key'),
            ),
          ),
        TextField(
          key: const Key('speech-server-model'),
          controller: _model,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Model',
            hintText: 'kokoro',
          ),
        ),
        if (_modelsFound != null && _modelsFound!.isNotEmpty)
          _picker(
            'Models found',
            _modelsFound!,
            _model,
            const Key('speech-server-models-found'),
          ),
        TextField(
          key: const Key('speech-server-voice'),
          controller: _voice,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Voice',
            hintText: 'af_heart',
          ),
        ),
        if (_voicesFound != null && _voicesFound!.isNotEmpty)
          _picker(
            'Voices found',
            _voicesFound!,
            _voice,
            const Key('speech-server-voices-found'),
          ),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            FilledButton(
              key: const Key('speech-server-save'),
              onPressed: _saving ? null : () => unawaited(_save()),
              child: Text(
                saved != null && widget.settings.serverReady
                    ? 'Save'
                    : 'Save and use',
              ),
            ),
            OutlinedButton(
              key: const Key('speech-server-find-voices'),
              onPressed: _canFind ? () => unawaited(_find(voices: true)) : null,
              child: const Text('Find voices'),
            ),
            OutlinedButton(
              key: const Key('speech-server-find-models'),
              onPressed: _canFind
                  ? () => unawaited(_find(voices: false))
                  : null,
              child: const Text('Find models'),
            ),
          ],
        ),
        if (dirty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'You have unsaved changes. Press Save to use them.',
              key: const Key('speech-server-unsaved'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (!_canFind)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Finding voices and models works after you save and confirm '
              'this address. Typing them always works.',
              key: Key('speech-server-find-hint'),
            ),
          ),
        if (_saveError case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              error,
              key: const Key('speech-server-save-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_discoveryError case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(error, key: const Key('speech-server-discovery-error')),
          ),
        if (notReady)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              widget.speech.available
                  ? 'Not ready: save and confirm the address. Narration is '
                        'read by your device\'s voices.'
                  : 'Not ready: save and confirm the address. Nothing is '
                        'read until then.',
              key: const Key('speech-server-not-ready'),
            ),
          ),
      ],
    );
  }
}
