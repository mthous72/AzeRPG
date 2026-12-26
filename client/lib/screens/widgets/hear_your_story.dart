// **Hear your story better** (#1166), the optional voice item on Get started.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/settings/read_aloud_settings_store.dart';
import '../../services/speech/kokoro/kokoro_voice_store.dart';
import '../../services/speech/speech_service.dart';
import '../../theme/storybook_theme.dart';
import 'play/kokoro_panel.dart';
import 'play/read_aloud.dart';

/// Two suggestions, this device's voice and the more natural one, each to
/// hear and to choose, and whether new replies are read aloud. The choices
/// are the play screen's own settings. Shows nothing where nothing can read.
class HearYourStory extends StatefulWidget {
  const HearYourStory({
    required this.speech,
    required this.settings,
    this.onOpenProviders,
    super.key,
  });

  final SpeechService speech;
  final ReadAloudSettingsStore settings;

  /// The Providers page, for a cloud voice's key under **More voices**.
  final Future<void> Function()? onOpenProviders;

  @override
  State<HearYourStory> createState() => _HearYourStoryState();
}

class _HearYourStoryState extends State<HearYourStory>
    with AutomaticKeepAliveClientMixin {
  SpeechService get _speech => widget.speech;
  ReadAloudSettingsStore get _settings => widget.settings;

  static const _deviceKey = 'preview:device';

  /// Set once the voices and the device have been looked at, so nothing is
  /// offered that is taken back a moment later.
  bool _checked = false;

  // Scrolling past it does not stop a sample or look everything up again.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await _settings.load();
      await _speech.ensureReady();
      final setup = _speech.kokoro;
      // A download under way says for itself how it is going.
      if (setup != null && setup.store.state is! KokoroDownloading) {
        await setup.refresh();
      }
    } on Object catch (error) {
      debugPrint('voice check failed: ${error.runtimeType}');
    }
    if (mounted) setState(() => _checked = true);
  }

  @override
  void dispose() {
    // A sample does not play on after the page is left.
    if (_speech.playingKey?.startsWith('preview') ?? false) {
      scheduleMicrotask(() => unawaited(_speech.stop()));
    }
    // The natural voice holds a lot of memory once it has spoken.
    scheduleMicrotask(() => unawaited(_speech.releaseKokoro()));
    super.dispose();
  }

  /// Chooses the natural voice when the download that is starting finishes,
  /// unless the player chose another voice meanwhile.
  VoidCallback _followDownload() {
    final settings = _settings;
    (Object?, bool, bool) choice() =>
        (settings.provider, settings.serverSelected, settings.kokoroSelected);
    final before = choice();
    return () {
      if (choice() != before) return;
      unawaited(settings.selectKokoro().catchError((Object _) {}));
    };
  }

  Widget _sample(String key, String playing, VoidCallback play) {
    final trying = _speech.playingKey == playing;
    return OutlinedButton.icon(
      key: Key(key),
      onPressed: trying ? () => unawaited(_speech.stop()) : play,
      icon: Icon(trying ? Icons.stop : Icons.play_arrow),
      label: Text(trying ? 'Stop' : 'Try it'),
    );
  }

  Widget _chosen(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const ExcludeSemantics(child: Icon(Icons.check_circle, size: 20)),
      const SizedBox(width: StorybookSpacing.small),
      Text('In use', style: Theme.of(context).textTheme.labelLarge),
    ],
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListenableBuilder(
      listenable: Listenable.merge([
        _speech,
        _settings,
        ?_speech.kokoro?.store,
      ]),
      builder: _content,
    );
  }

  Widget _content(BuildContext context, Widget? _) {
    final setup = _speech.kokoro;
    final device = _speech.available;
    final natural = setup != null && setup.store.state is! KokoroUnavailable;
    if (!_checked || !device && !natural) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final other = _settings.provider != null || _settings.serverSelected;
    final deviceInUse = !other && !_speech.kokoroUsable;
    return Column(
      key: const Key('hear-your-story'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: StorybookSpacing.small,
      children: [
        Semantics(
          header: true,
          child: Text('Hear your story better', style: text.titleMedium),
        ),
        Text(
          device
              ? 'Stories can already be read aloud in this device\'s voice. '
                    'You can choose a better one. This is optional.'
              : 'A voice you can download reads your story aloud. This is '
                    'optional.',
        ),
        if (other)
          const Text(
            'Another voice is chosen now. Find it under More voices.',
            key: Key('hear-other-voice'),
          ),
        if (device) ...[
          Text('This device\'s voice', style: text.titleSmall),
          const Text('Ready now, with no download.'),
          Wrap(
            spacing: StorybookSpacing.small,
            runSpacing: StorybookSpacing.small,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (deviceInUse)
                _chosen(context)
              else
                FilledButton(
                  key: const Key('hear-use-device'),
                  onPressed: () => unawaited(
                    _settings.setProvider(null).catchError((Object _) {}),
                  ),
                  child: const Text('Use this voice'),
                ),
              _sample(
                'hear-try-device',
                _deviceKey,
                () => unawaited(
                  _speech.previewDevice(_deviceKey, ReadAloudDialog.sample),
                ),
              ),
            ],
          ),
        ],
        if (natural) ...[
          Text('A more natural voice', style: text.titleSmall),
          const Text(
            'A free voice that runs on this device and works offline. '
            'English only.',
          ),
          KokoroPanel(setup: setup, follow: _followDownload),
          if (setup.installed)
            Wrap(
              spacing: StorybookSpacing.small,
              runSpacing: StorybookSpacing.small,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: _speech.kokoroUsable
                  ? [
                      _chosen(context),
                      _sample(
                        'hear-try-natural',
                        'preview',
                        () =>
                            unawaited(_speech.preview(ReadAloudDialog.sample)),
                      ),
                    ]
                  : [
                      FilledButton(
                        key: const Key('hear-use-natural'),
                        onPressed: () => unawaited(
                          _settings.selectKokoro().catchError((Object _) {}),
                        ),
                        child: const Text('Use this voice'),
                      ),
                    ],
            ),
        ],
        SwitchListTile(
          key: const Key('hear-auto'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Read new replies aloud'),
          subtitle: const Text('Off while a screen reader is on.'),
          value: _settings.autoRead,
          onChanged: (on) =>
              unawaited(_settings.setAutoRead(on).catchError((Object _) {})),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('hear-more-voices'),
            onPressed: () => unawaited(
              showReadAloudDialog(
                context,
                speech: _speech,
                settings: _settings,
                onOpenProviders: widget.onOpenProviders,
              ),
            ),
            child: const Text('More voices'),
          ),
        ),
      ],
    );
  }
}
