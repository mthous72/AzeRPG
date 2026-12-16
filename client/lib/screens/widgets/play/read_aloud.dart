import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../services/settings/read_aloud_settings_store.dart';
import '../../../services/speech/speech_engine.dart';
import '../../../services/speech/speech_service.dart';
import '../../../theme/storybook_theme.dart';

/// The passage key [SpeechService] reads a narration under (#769): its
/// place in the conversation and its text, as messages have no ID.
String passageKey(int index, String text) => '$index:${text.hashCode}';

/// Reads a finished narration aloud, or stops it while it is read (#769).
class ReadAloudButton extends StatelessWidget {
  const ReadAloudButton(
      {super.key,
      required this.speech,
      required this.passageKey,
      required this.text});

  final SpeechService speech;
  final String passageKey;
  final String text;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: speech,
        builder: (context, _) {
          final playing = speech.playingKey == passageKey;
          final label = playing ? 'Stop reading' : 'Read aloud';
          return IconButton(
            key: Key('read-aloud-$passageKey'),
            tooltip: label,
            visualDensity: VisualDensity.compact,
            onPressed: () => unawaited(
                playing ? speech.stop() : speech.play(passageKey, text)),
            icon: Icon(playing ? Icons.stop : Icons.volume_up_outlined,
                semanticLabel: label),
          );
        },
      );
}

/// Opens the read-aloud settings (#769): voice, speed, Read new replies
/// aloud and Try it. Changes apply and are saved at once.
Future<void> showReadAloudDialog(BuildContext context,
        {required SpeechService speech,
        required ReadAloudSettingsStore settings}) =>
    showDialog<void>(
        context: context,
        builder: (_) => ReadAloudDialog(speech: speech, settings: settings));

class ReadAloudDialog extends StatelessWidget {
  const ReadAloudDialog(
      {super.key, required this.speech, required this.settings});

  final SpeechService speech;
  final ReadAloudSettingsStore settings;

  static const sample =
      'The lantern swung on its hook as the cart rolled into the village.';

  /// The voices to offer: those in the app's language, then the rest only
  /// when none is, each group by locale and name. The saved voice is kept
  /// in the list even when it is in another language.
  static List<SpeechVoice> offered(
      List<SpeechVoice> voices, String language, SpeechVoice? saved) {
    String languageOf(SpeechVoice voice) =>
        voice.locale.split(RegExp('[-_]')).first.toLowerCase();
    final matching = voices
        .where((voice) => languageOf(voice) == language.toLowerCase())
        .toList();
    final list = matching.isEmpty ? [...voices] : matching;
    if (saved != null && voices.contains(saved) && !list.contains(saved)) {
      list.add(saved);
    }
    list.sort((a, b) {
      final byLocale = a.locale.compareTo(b.locale);
      return byLocale != 0 ? byLocale : a.name.compareTo(b.name);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([speech, settings]),
        builder: (context, _) {
          final language = Localizations.localeOf(context).languageCode;
          final voices = offered(speech.voices, language, settings.voice);
          final saved = voices.contains(settings.voice) ? settings.voice : null;
          final trying = speech.playingKey == 'preview';
          return AlertDialog(
            title: const Text('Read aloud'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Narration is read by your device\'s voices. '
                      'The story text stays on this device.'),
                  const SizedBox(height: StorybookSpacing.medium),
                  Text('Voice', style: Theme.of(context).textTheme.titleSmall),
                  DropdownButton<SpeechVoice?>(
                    key: const Key('read-aloud-voice'),
                    isExpanded: true,
                    value: saved,
                    onChanged: (voice) => unawaited(
                        settings.setVoice(voice).catchError((Object _) {})),
                    items: [
                      const DropdownMenuItem<SpeechVoice?>(
                          value: null, child: Text('Device default')),
                      for (final voice in voices)
                        DropdownMenuItem<SpeechVoice?>(
                            value: voice,
                            child: Text('${voice.name} (${voice.locale})',
                                overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  const SizedBox(height: StorybookSpacing.medium),
                  Text('Speed', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: StorybookSpacing.small),
                  SegmentedButton<int>(
                    key: const Key('read-aloud-speed'),
                    showSelectedIcon: false,
                    segments: [
                      for (final step in ReadAloudSpeed.steps)
                        ButtonSegment(
                            value: step, label: Text('${_speedLabel(step)}×')),
                    ],
                    selected: {settings.speedPercent},
                    onSelectionChanged: (chosen) => unawaited(settings
                        .setSpeed(chosen.single)
                        .catchError((Object _) {})),
                  ),
                  const SizedBox(height: StorybookSpacing.small),
                  SwitchListTile(
                    key: const Key('read-aloud-auto'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Read new replies aloud'),
                    subtitle: const Text('Each reply is read once it has '
                        'finished. Off while a screen reader is on.'),
                    value: settings.autoRead,
                    onChanged: (on) => unawaited(
                        settings.setAutoRead(on).catchError((Object _) {})),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton.icon(
                key: const Key('read-aloud-try'),
                onPressed: () =>
                    unawaited(trying ? speech.stop() : speech.preview(sample)),
                icon: Icon(trying ? Icons.stop : Icons.play_arrow),
                label: Text(trying ? 'Stop' : 'Try it'),
              ),
              TextButton(
                  key: const Key('read-aloud-close'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close')),
            ],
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
