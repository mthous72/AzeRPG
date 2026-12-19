import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../services/settings/read_aloud_settings_store.dart';
import '../../../services/speech/campaign_voices.dart';
import '../../../services/speech/story_voices_service.dart';
import '../../../services/speech/kokoro/kokoro_clip_source.dart';
import '../../../services/speech/cloud_voice_provider.dart';
import '../../../services/speech/speech_engine.dart';
import '../../../services/speech/speech_service.dart';
import '../../../services/speech/voice_assignment.dart'
    show offeredVoices, voiceWarning;
import '../../../theme/storybook_theme.dart';
import '../link_opener.dart';
import 'cloud_voice_confirm.dart';
import 'kokoro_panel.dart';
import 'play_banners.dart' show PlayNote;
import 'speech_server_form.dart';

/// The passage key [SpeechService] reads a narration under (#769): its
/// place in the conversation and its text, as messages have no ID.
String passageKey(int index, String text) => '$index:${text.hashCode}';

/// Reads a finished narration aloud, or stops it while it is read (#769).
class ReadAloudButton extends StatelessWidget {
  const ReadAloudButton({
    super.key,
    required this.speech,
    required this.passageKey,
    required this.text,
    this.campaignId,
    this.voices,
  });

  final SpeechService speech;
  final String passageKey;
  final String text;

  /// The campaign the narration belongs to (#770).
  final String? campaignId;

  /// The story's speakers and chosen voices, read when the button is
  /// pressed (#772). Null reads the passage in one voice.
  final SpeechVoices? Function()? voices;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: speech,
    builder: (context, _) {
      final playing = speech.playingKey == passageKey;
      // A cloud voice is loading until its audio begins (#770).
      final loading = speech.loadingKey == passageKey;
      // The on-device voice reports how far it is (#898).
      final progress = loading ? speech.preparingProgress : null;
      // The next clip is late after audio has played (#816).
      final buffering = speech.bufferingKey == passageKey;
      final label = buffering
          ? 'Buffering, tap to stop'
          : progress != null
          ? 'Preparing voice (${progress.done} of ${progress.total} '
                'sentences), tap to stop'
          : loading && speech.preparingKokoro
          ? 'Preparing voice, tap to stop'
          : loading
          ? 'Loading voice, tap to stop'
          : playing
          ? 'Stop reading'
          : 'Read aloud';
      return IconButton(
        key: Key('read-aloud-$passageKey'),
        tooltip: label,
        visualDensity: VisualDensity.compact,
        onPressed: () => unawaited(
          playing
              ? speech.stop()
              : speech.play(
                  passageKey,
                  text,
                  campaignId: campaignId,
                  voices: voices?.call(),
                ),
        ),
        icon: loading
            ? Semantics(
                label: label,
                child: SizedBox(
                  key: const Key('read-aloud-loading'),
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    value: progress == null || progress.total == 0
                        ? null
                        : progress.done / progress.total,
                  ),
                ),
              )
            : Icon(
                playing ? Icons.stop : Icons.volume_up_outlined,
                semanticLabel: label,
              ),
      );
    },
  );
}

/// Opens the read-aloud settings (#769): voice provider, voice, speed, Read
/// new replies aloud and Try it. Changes apply and are saved at once.
/// [onOpenProviders] opens the Providers page, where keys are entered.
Future<void> showReadAloudDialog(
  BuildContext context, {
  required SpeechService speech,
  required ReadAloudSettingsStore settings,
  Future<void> Function()? onOpenProviders,
  LinkOpener openLink = openLinkExternally,
  StoryVoicesService? storyVoices,
  String? campaignId,
  VoidCallback? onVoicesChanged,
}) => showDialog<void>(
  context: context,
  builder: (_) => ReadAloudDialog(
    speech: speech,
    settings: settings,
    onOpenProviders: onOpenProviders,
    openLink: openLink,
    storyVoices: storyVoices,
    campaignId: campaignId,
    onVoicesChanged: onVoicesChanged,
  ),
);

class ReadAloudDialog extends StatefulWidget {
  const ReadAloudDialog({
    super.key,
    required this.speech,
    required this.settings,
    this.onOpenProviders,
    this.openLink = openLinkExternally,
    this.storyVoices,
    this.campaignId,
    this.onVoicesChanged,
  });

  final SpeechService speech;
  final ReadAloudSettingsStore settings;

  /// With [campaignId], the Story voices section: a voice for the narrator
  /// and each NPC of that story (#772). Opened from the Providers page there
  /// is neither, and the dialog is as it was.
  final StoryVoicesService? storyVoices;
  final String? campaignId;

  /// Called after a story voice is saved, so the play screen reads the new
  /// choice.
  final VoidCallback? onVoicesChanged;

  /// Opens the Providers page; the dialog checks the keys again when it
  /// returns (#770).
  final Future<void> Function()? onOpenProviders;
  final LinkOpener openLink;

  static const sample =
      'The lantern swung on its hook as the cart rolled into the village.';

  /// The voices to offer: those in the app's language, then the rest only
  /// when none is, each group by locale and name. The saved voice is kept
  /// in the list even when it is in another language.
  static List<SpeechVoice> offered(
    List<SpeechVoice> voices,
    String language,
    SpeechVoice? saved,
  ) {
    return offeredVoices(voices, language, saved);
  }

  @override
  State<ReadAloudDialog> createState() => _ReadAloudDialogState();
}

class _ReadAloudDialogState extends State<ReadAloudDialog> {
  SpeechService get _speech => widget.speech;
  ReadAloudSettingsStore get _settings => widget.settings;

  /// Which providers have a key, as last checked.
  final _hasKey = <CloudVoiceProvider, bool>{};

  /// The provider whose key the player asked for and has not saved.
  CloudVoiceProvider? _needsKey;

  /// The voices of the chosen cloud provider, once loaded.
  List<SpeechVoice>? _cloudVoices;
  CloudVoiceProvider? _cloudVoicesOf;
  String? _cloudVoicesError;
  bool _disposed = false;

  /// Whether the speech server form is open: the player tapped Speech
  /// server and has not finished saving it (#815).
  bool _serverFormOpen = false;

  /// Whether the Kokoro panel is open: the player chose it and it is not
  /// yet saved as the provider, as when it still has to be downloaded.
  bool _kokoroOpen = false;

  /// Whether the speech server form holds changes that are not saved.
  bool _serverDirty = false;

  /// Set when Try it was pressed with unsaved changes.
  bool _tryNeedsSave = false;

  bool get _unsaved => _serverShown && _serverDirty;

  void _setServerDirty(bool dirty) {
    if (!mounted || dirty == _serverDirty) return;
    setState(() {
      _serverDirty = dirty;
      if (!dirty) _tryNeedsSave = false;
    });
  }

  /// Closes the dialog, asking first when the speech server form holds
  /// unsaved changes.
  Future<void> _close() async {
    if (_unsaved) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const ValueKey('read-aloud-unsaved'),
          title: const Text('Unsaved changes'),
          content: const Text(
            'Your speech server changes are not saved, so they will not be '
            'used. Leave without saving?',
          ),
          actions: [
            TextButton(
              key: const Key('read-aloud-keep-editing'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              key: const Key('read-aloud-discard'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Leave without saving'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  bool get _cloudSupported => _speech.cloud != null;

  /// Whether the provider control is offered at all.
  bool get _providerOffered =>
      _cloudSupported || _speech.serverOffered || _kokoroOffered;

  bool get _kokoroOffered => _speech.kokoro != null;

  bool get _serverShown => _serverFormOpen || _settings.serverSelected;

  bool get _kokoroShown =>
      !_serverShown && (_kokoroOpen || _settings.kokoroSelected);

  @override
  void initState() {
    super.initState();
    _settings.addListener(_settingsChanged);
    _speech.kokoro?.store.addListener(_kokoroChanged);
    unawaited(_speech.kokoro?.refresh());
    unawaited(_refresh());
    if (_storyOffered) unawaited(_loadStory());
  }

  @override
  void dispose() {
    _disposed = true;
    _settings.removeListener(_settingsChanged);
    _speech.kokoro?.store.removeListener(_kokoroChanged);
    super.dispose();
  }

  void _settingsChanged() {
    unawaited(_loadCloudVoices());
    unawaited(_loadChoices());
  }

  // Story voices (#772).
  StoryVoices? _story;
  StoryVoiceChoices? _choices;
  final _providerKey = GlobalKey();

  bool get _storyOffered =>
      widget.storyVoices != null && widget.campaignId != null;

  /// Reads the story's speakers and voices, then the voices on offer.
  Future<void> _loadStory() async {
    final service = widget.storyVoices;
    final campaignId = widget.campaignId;
    if (service == null || campaignId == null) return;
    final story = await service.load(campaignId);
    if (_disposed) return;
    setState(() => _story = story);
    await _loadChoices();
  }

  SpeechVoices? _speechVoices() {
    final story = _story;
    if (story == null || story.speakers.cast.isEmpty || !mounted) return null;
    return SpeechVoices(
      cast: story.speakers.cast,
      overrides: story.voices,
      language: Localizations.localeOf(context).languageCode,
    );
  }

  Future<void> _loadChoices() async {
    final voices = _speechVoices();
    if (voices == null || _disposed) return;
    try {
      final choices = await _speech.storyVoiceChoices(voices);
      if (_disposed) return;
      setState(() => _choices = choices);
    } catch (_) {
      if (!_disposed) setState(() => _choices = null);
    }
  }

  Future<void> _chooseStoryVoice(String speaker, SpeechVoice? voice) async {
    final service = widget.storyVoices;
    final campaignId = widget.campaignId;
    final choices = _choices;
    if (service == null || campaignId == null || choices == null) return;
    try {
      await service.setVoice(campaignId, speaker, choices.providerId, voice);
    } catch (_) {
      return;
    }
    widget.onVoicesChanged?.call();
    await _loadStory();
  }

  Future<void> _allAutomatic() async {
    final service = widget.storyVoices;
    final campaignId = widget.campaignId;
    if (service == null || campaignId == null) return;
    try {
      await service.clear(campaignId);
    } catch (_) {
      return;
    }
    widget.onVoicesChanged?.call();
    await _loadStory();
  }

  void _showProviderControl() {
    final target = _providerKey.currentContext;
    if (target != null) {
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 200),
        ),
      );
    }
  }

  String _voiceLabel(SpeechVoice voice) =>
      voice.locale.isEmpty ? voice.name : '${voice.name} (${voice.locale})';

  Widget _storyVoicesSection(BuildContext context) {
    final story = _story;
    final choices = _choices;
    if (story == null ||
        choices == null ||
        story.speakers.npcs.isEmpty ||
        _serverShown && !_settings.serverReady ||
        _kokoroShown && !_speech.kokoroUsable) {
      return const SizedBox.shrink();
    }
    final speakers = [
      (id: narratorVoiceKey, name: 'Narrator'),
      for (final npc in story.speakers.npcs) (id: npc.id, name: npc.name),
    ];
    final warning = voiceWarning(
      availableCount: choices.available.length,
      speakerCount: speakers.length,
      providerId: choices.providerId,
    );
    final overrides = story.voices.overridesFor(choices.providerId);
    return Column(
      key: const Key('story-voices'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Story voices', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: StorybookSpacing.small),
        if (warning != null)
          PlayNote(
            key: const Key('story-voices-warning'),
            icon: Icons.warning_amber_outlined,
            content: Text(warning.message),
            actions: [
              if (warning.showCloudLink && _cloudSupported)
                TextButton(
                  key: const Key('story-voices-cloud'),
                  onPressed: _showProviderControl,
                  child: const Text('Use a cloud voice'),
                ),
            ],
          ),
        for (final speaker in speakers)
          _storyVoiceRow(context, speaker, choices, overrides[speaker.id]),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('story-voices-reset'),
            onPressed: story.voices.isEmpty
                ? null
                : () => unawaited(_allAutomatic()),
            child: const Text('All automatic'),
          ),
        ),
        const SizedBox(height: StorybookSpacing.medium),
      ],
    );
  }

  Widget _storyVoiceRow(
    BuildContext context,
    ({String id, String name}) speaker,
    StoryVoiceChoices choices,
    SpeechVoice? chosen,
  ) {
    final available = choices.available;
    final selected = chosen == null
        ? null
        : available.where((voice) => voice.name == chosen.name).firstOrNull;
    final unavailable = choices.assignment.unavailable.contains(speaker.id);
    final resolved = choices.voiceOf(speaker.id);
    final trying = _speech.playingKey == 'preview:${speaker.id}';
    final label = '${speaker.name} voice';
    final automatic = unavailable
        ? 'Automatic (saved voice unavailable)'
        : resolved == null
        ? 'Automatic: device default'
        : 'Automatic: ${_voiceLabel(resolved)}';
    return Semantics(
      container: true,
      label: label,
      child: Padding(
        padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(speaker.name),
            Row(
              children: [
                Expanded(
                  child: DropdownButton<SpeechVoice?>(
                    key: Key('story-voice-${speaker.id}'),
                    isExpanded: true,
                    value: selected,
                    hint: const Text('Loading voices'),
                    onChanged: (voice) =>
                        unawaited(_chooseStoryVoice(speaker.id, voice)),
                    items: [
                      DropdownMenuItem<SpeechVoice?>(
                        value: null,
                        child: Text(
                          selected == null ? automatic : 'Automatic',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final voice in available)
                        DropdownMenuItem<SpeechVoice?>(
                          value: voice,
                          child: Text(
                            _voiceLabel(voice),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  key: Key('story-voice-try-${speaker.id}'),
                  tooltip: trying ? 'Stop' : 'Try $label',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: !trying && !_speech.canRead
                      ? null
                      : () => unawaited(
                          trying
                              ? _speech.stop()
                              : _speech.previewVoice(
                                  'preview:${speaker.id}',
                                  ReadAloudDialog.sample,
                                  resolved,
                                ),
                        ),
                  icon: Icon(trying ? Icons.stop : Icons.play_arrow),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The choice is saved only once the voice is installed (#898).
  void _kokoroChanged() {
    final setup = _speech.kokoro;
    if (setup == null || _disposed) return;
    if (_kokoroOpen && setup.installed && !_settings.kokoroSelected) {
      unawaited(_settings.selectKokoro().catchError((Object _) {}));
    }
    if (mounted) setState(() {});
  }

  /// Chooses Kokoro (#898): at once when it is installed, otherwise the
  /// panel opens to download it, and the choice follows the install.
  Future<void> _chooseKokoro() async {
    final setup = _speech.kokoro;
    if (setup == null) return;
    setState(() {
      _needsKey = null;
      _serverFormOpen = false;
      _kokoroOpen = true;
    });
    await setup.refresh();
    if (!mounted) return;
    if (setup.installed) {
      await _settings.selectKokoro().catchError((Object _) {});
    }
  }

  /// Checks which providers have a key, then loads the voices.
  Future<void> _refresh() async {
    final access = _speech.cloud;
    if (access == null) return;
    for (final provider in CloudVoiceProvider.values) {
      final has = await access.hasKey(provider);
      if (_disposed) return;
      _hasKey[provider] = has;
    }
    if (_needsKey case final provider? when _hasKey[provider] ?? false) {
      _needsKey = null;
    }
    if (mounted) setState(() {});
    await _loadCloudVoices();
  }

  bool _ready(CloudVoiceProvider provider) =>
      (_hasKey[provider] ?? false) && _settings.isConfirmed(provider);

  /// The cloud provider in use: chosen, with a key and confirmed.
  CloudVoiceProvider? get _cloudInUse {
    final provider = _settings.provider;
    return provider != null && _ready(provider) ? provider : null;
  }

  Future<void> _loadCloudVoices() async {
    if (_disposed) return;
    final provider = _cloudInUse;
    if (provider == null) {
      if (_cloudVoicesOf != null) {
        setState(() {
          _cloudVoicesOf = null;
          _cloudVoices = null;
          _cloudVoicesError = null;
        });
      }
      return;
    }
    if (_cloudVoicesOf == provider && _cloudVoices != null) return;
    _cloudVoicesOf = provider;
    _cloudVoices = null;
    _cloudVoicesError = null;
    try {
      final voices = await _speech.cloudVoicesFor(provider);
      if (_disposed || _cloudVoicesOf != provider) return;
      setState(() => _cloudVoices = voices);
    } catch (error) {
      if (_disposed || _cloudVoicesOf != provider) return;
      setState(() {
        _cloudVoices = const [];
        _cloudVoicesError = error is SpeechFailure
            ? error.userMessage
            : 'The voices could not be loaded.';
      });
    }
  }

  Future<void> _openProviders() async {
    await widget.onOpenProviders?.call();
    await _refresh();
  }

  /// Applies the player's choice of voice provider (#770): Device at once,
  /// a cloud provider only with a key and a confirmation.
  Future<void> _choose(CloudVoiceProvider? provider) async {
    setState(() {
      _serverFormOpen = false;
      _kokoroOpen = false;
    });
    if (provider == null) {
      setState(() => _needsKey = null);
      await _settings.setProvider(null).catchError((Object _) {});
      return;
    }
    final access = _speech.cloud;
    if (access == null) return;
    final has = await access.hasKey(provider);
    if (!mounted) return;
    _hasKey[provider] = has;
    if (!has) {
      setState(() => _needsKey = provider);
      return;
    }
    setState(() => _needsKey = null);
    if (!_settings.isConfirmed(provider)) {
      final confirmed = await showCloudVoiceConfirm(
        context,
        provider,
        openLink: widget.openLink,
      );
      if (!confirmed || !mounted) return;
      await _settings.confirm(provider).catchError((Object _) {});
    }
    await _settings.setProvider(provider).catchError((Object _) {});
    await _loadCloudVoices();
  }

  /// Chooses the speech server (#815): at once when its profile is saved
  /// and confirmed, otherwise the form opens to finish it.
  Future<void> _chooseServer() async {
    setState(() {
      _needsKey = null;
      _serverFormOpen = true;
      _kokoroOpen = false;
    });
    final saved = _settings.speechServer;
    if (saved != null &&
        saved.isComplete &&
        _settings.isServerConfirmed(saved)) {
      await _settings.selectServer().catchError((Object _) {});
    }
  }

  String get _intro {
    if (_speech.kokoroUsable) {
      return 'Narration is read on this device by the Kokoro voice. '
          'The story text stays on this device.';
    }
    if (_settings.serverReady) {
      return 'Narration is sent to ${_settings.speechServer!.address.speechUri} '
          'to be read in its voice. The story provider\'s key is not used.';
    }
    final provider = _cloudInUse;
    return provider == null
        ? 'Narration is read by your device\'s voices. '
              'The story text stays on this device.'
        : 'Narration is sent to ${provider.displayName} to be read in its '
              'voice. Your ${provider.displayName} account is billed.';
  }

  Widget _providerControl(BuildContext context) {
    final chosen = _settings.provider;
    final note = _needsKey;
    final notReady = chosen != null && !_ready(chosen) && _hasKey.isNotEmpty;
    final hasKey = chosen != null && (_hasKey[chosen] ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Voice provider', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: StorybookSpacing.small),
        DropdownButton<String>(
          key: const Key('read-aloud-provider'),
          isExpanded: true,
          value: _serverShown
              ? 'server'
              : _kokoroShown
              ? 'kokoro'
              : chosen?.id ?? 'device',
          items: [
            const DropdownMenuItem(value: 'device', child: Text('Device')),
            if (_kokoroOffered)
              const DropdownMenuItem(
                value: 'kokoro',
                child: Text('Kokoro (on this device)'),
              ),
            if (_cloudSupported)
              for (final provider in CloudVoiceProvider.values)
                DropdownMenuItem(
                  value: provider.id,
                  child: Text(provider.displayName),
                ),
            if (_speech.serverOffered)
              const DropdownMenuItem(
                value: 'server',
                child: Text('Speech server'),
              ),
          ],
          onChanged: (value) {
            if (value == null) return;
            unawaited(
              value == 'server'
                  ? _chooseServer()
                  : value == 'kokoro'
                  ? _chooseKokoro()
                  : _choose(CloudVoiceProvider.byId(value)),
            );
          },
        ),
        if (_kokoroShown) ...[
          const SizedBox(height: StorybookSpacing.small),
          KokoroPanel(setup: _speech.kokoro!),
        ],
        if (_serverShown) ...[
          const SizedBox(height: StorybookSpacing.small),
          SpeechServerForm(
            speech: _speech,
            settings: _settings,
            onDirtyChanged: _setServerDirty,
          ),
        ],
        if (note != null) ...[
          const SizedBox(height: StorybookSpacing.small),
          Text(
            'Add your ${note.displayName} key on the Providers page',
            key: const Key('read-aloud-needs-key'),
          ),
          if (widget.onOpenProviders != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('read-aloud-open-providers'),
                onPressed: () => unawaited(_openProviders()),
                child: const Text('Providers'),
              ),
            ),
        ],
        if (notReady) ...[
          const SizedBox(height: StorybookSpacing.small),
          Text(
            hasKey
                ? 'Not ready: choose ${chosen.displayName} again to confirm. '
                      'Narration is read by your device\'s voices.'
                : 'Not ready: add the ${chosen.displayName} key on the '
                      'Providers page. Narration is read by your device\'s '
                      'voices.',
            key: const Key('read-aloud-not-ready'),
          ),
          if (hasKey)
            TextButton(
              key: const Key('read-aloud-confirm'),
              onPressed: () => unawaited(_choose(chosen)),
              child: const Text('Confirm'),
            )
          else if (widget.onOpenProviders != null && note == null)
            TextButton(
              key: const Key('read-aloud-open-providers'),
              onPressed: () => unawaited(_openProviders()),
              child: const Text('Providers'),
            ),
        ],
        const SizedBox(height: StorybookSpacing.medium),
      ],
    );
  }

  Widget _voiceControl(BuildContext context) {
    if (_serverShown) {
      return const Text(
        'The voice is set in the speech server profile.',
        key: Key('read-aloud-server-voice'),
      );
    }
    if (_kokoroShown) {
      if (!_speech.kokoro!.installed) {
        return const Text(
          'The voices are listed once the Kokoro voice is installed.',
          key: Key('read-aloud-kokoro-voice-later'),
        );
      }
      final saved =
          kokoroEnglishVoices.any(
            (voice) => voice.name == _settings.kokoroVoice,
          )
          ? _settings.kokoroVoice
          : kokoroDefaultVoice;
      return DropdownButton<String>(
        key: const Key('read-aloud-voice'),
        isExpanded: true,
        value: saved,
        onChanged: (name) {
          if (name != null) {
            unawaited(_settings.setKokoroVoice(name).catchError((Object _) {}));
          }
        },
        items: [
          for (final voice in kokoroEnglishVoices)
            DropdownMenuItem(
              value: voice.name,
              child: Text(
                '${voice.name} (${voice.locale})',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      );
    }
    final provider = _cloudInUse;
    if (provider == null) {
      final language = Localizations.localeOf(context).languageCode;
      final voices = ReadAloudDialog.offered(
        _speech.voices,
        language,
        _settings.voice,
      );
      final saved = voices.contains(_settings.voice) ? _settings.voice : null;
      if (!_speech.available) {
        return const Text(
          'No voice is installed on this device. Choose Speech server to '
          'read with your own server.',
          key: Key('read-aloud-no-device-voice'),
        );
      }
      return DropdownButton<SpeechVoice?>(
        key: const Key('read-aloud-voice'),
        isExpanded: true,
        value: saved,
        onChanged: (voice) =>
            unawaited(_settings.setVoice(voice).catchError((Object _) {})),
        items: [
          const DropdownMenuItem<SpeechVoice?>(
            value: null,
            child: Text('Device default'),
          ),
          for (final voice in voices)
            DropdownMenuItem<SpeechVoice?>(
              value: voice,
              child: Text(
                '${voice.name} (${voice.locale})',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      );
    }
    final voices = _cloudVoices ?? const <SpeechVoice>[];
    final chosen =
        _settings.cloudVoice(provider) ??
        (provider == CloudVoiceProvider.gemini
            ? CloudVoiceProvider.geminiVoices.first
            : null);
    final known = voices.any((voice) => voice.name == chosen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButton<String>(
          key: const Key('read-aloud-voice'),
          isExpanded: true,
          value: known ? chosen : null,
          hint: Text(
            _cloudVoices == null ? 'Loading voices' : 'Choose a voice',
          ),
          onChanged: (voice) => unawaited(
            _settings.setCloudVoice(provider, voice).catchError((Object _) {}),
          ),
          items: [
            for (final voice in voices)
              DropdownMenuItem<String>(
                value: voice.name,
                child: Text(
                  voice.locale.isEmpty
                      ? voice.name
                      : '${voice.locale} (${voice.name})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        if (_cloudVoicesError case final error?)
          Text(error, key: const Key('read-aloud-voices-error')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_speech, _settings]),
    builder: (context, _) {
      final trying = _speech.playingKey == 'preview';
      final problem = _speech.problem;
      final tryProblem =
          problem != null && problem.passageKey.startsWith('preview')
          ? problem
          : null;
      return PopScope(
        canPop: !_unsaved,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_close());
        },
        child: AlertDialog(
          title: const Text('Read aloud'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_intro, key: const Key('read-aloud-intro')),
                      const SizedBox(height: StorybookSpacing.medium),
                      if (_providerOffered)
                        KeyedSubtree(
                          key: _providerKey,
                          child: _providerControl(context),
                        ),
                      Text(
                        'Voice',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      _voiceControl(context),
                      const SizedBox(height: StorybookSpacing.medium),
                      if (_storyOffered) _storyVoicesSection(context),
                      Text(
                        'Speed',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: StorybookSpacing.small),
                      SegmentedButton<int>(
                        key: const Key('read-aloud-speed'),
                        showSelectedIcon: false,
                        segments: [
                          for (final step in ReadAloudSpeed.steps)
                            ButtonSegment(
                              value: step,
                              label: Text('${_speedLabel(step)}×'),
                            ),
                        ],
                        selected: {_settings.speedPercent},
                        onSelectionChanged: (chosen) => unawaited(
                          _settings
                              .setSpeed(chosen.single)
                              .catchError((Object _) {}),
                        ),
                      ),
                      const SizedBox(height: StorybookSpacing.small),
                      SwitchListTile(
                        key: const Key('read-aloud-auto'),
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Read new replies aloud'),
                        subtitle: const Text(
                          'Each reply is read once it has '
                          'finished. Off while a screen reader is on.',
                        ),
                        value: _settings.autoRead,
                        onChanged: (on) => unawaited(
                          _settings.setAutoRead(on).catchError((Object _) {}),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_tryNeedsSave && _unsaved) ...[
                const SizedBox(height: StorybookSpacing.small),
                Text(
                  'Save your speech server changes first. Try it uses the '
                  'saved settings.',
                  key: const Key('read-aloud-save-first'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (tryProblem != null) ...[
                const SizedBox(height: StorybookSpacing.small),
                Text(
                  tryProblem.message,
                  key: const Key('read-aloud-problem'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                if (_speech.canRead)
                  TextButton(
                    key: const Key('read-aloud-retry'),
                    onPressed: () => unawaited(_speech.retry(tryProblem)),
                    child: const Text('Retry'),
                  ),
                if (_speech.available)
                  TextButton(
                    key: const Key('read-aloud-use-device'),
                    onPressed: () =>
                        unawaited(_speech.useDeviceVoice(tryProblem)),
                    child: const Text('Use device voice'),
                  ),
              ],
            ],
          ),
          actions: [
            TextButton.icon(
              key: const Key('read-aloud-try'),
              onPressed: !trying && !_speech.canRead
                  ? null
                  : () {
                      if (!trying && _unsaved) {
                        setState(() => _tryNeedsSave = true);
                        return;
                      }
                      unawaited(
                        trying
                            ? _speech.stop()
                            : _speech.preview(ReadAloudDialog.sample),
                      );
                    },
              icon: Icon(trying ? Icons.stop : Icons.play_arrow),
              label: Text(trying ? 'Stop' : 'Try it'),
            ),
            TextButton(
              key: const Key('read-aloud-close'),
              onPressed: () => unawaited(_close()),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    },
  );

  /// 75 as "0.75", 100 as "1.0", 125 as "1.25".
  static String _speedLabel(int percent) {
    final value = percent / 100;
    return value == value.truncateToDouble()
        ? value.toStringAsFixed(1)
        : value.toString();
  }
}
