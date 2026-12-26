// The Get started page (#1165): each setup item, whether it is done, and one
// clear next step. It opens on a first install and from Tools › Get started.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';

/// What the page shows as done, read from the real settings each time.
typedef GetStartedState = ({
  /// The provider that tells new stories can play. Null when this build asks
  /// no model, so there is nothing to connect.
  bool? storyteller,

  /// There is a story on this device.
  bool story,
});

/// The checklist. Only the storyteller is required; **Explore first** leaves
/// at any time.
class GetStartedPage extends StatefulWidget {
  const GetStartedPage({
    required this.load,
    required this.onConnect,
    required this.onStarterQuests,
    required this.onOwnCard,
    required this.onOwnCampaign,
    required this.onExplore,
    this.notice,
    this.memory,
    this.voice,
    this.comfort,
    this.onRestore,
    super.key,
  });

  final Future<GetStartedState> Function() load;

  /// Opens the provider step; completes when the player is back.
  final Future<void> Function() onConnect;
  final VoidCallback onStarterQuests;
  final VoidCallback onOwnCard;
  final VoidCallback onOwnCampaign;
  final VoidCallback onExplore;

  /// The usage log notice, which must be seen on a first install (#967).
  final Widget? notice;

  /// The optional Memory enhancement item (#1167).
  final Widget? memory;

  /// The optional Hear your story item (#1166).
  final Widget? voice;

  /// The optional Make it yours item (#1168).
  final Widget? comfort;

  /// Restores a backup; true when something came back (#1168).
  final Future<bool> Function()? onRestore;

  @override
  State<GetStartedPage> createState() => _GetStartedPageState();
}

class _GetStartedPageState extends State<GetStartedPage> {
  GetStartedState? _state;

  /// A backup was restored here, so what it could not bring back is said.
  bool _restored = false;

  /// Counts restores, so the items read the restored settings again.
  int _restores = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final state = await widget.load();
    if (mounted) setState(() => _state = state);
  }

  Future<void> _connect() async {
    await widget.onConnect();
    if (mounted) await _load();
  }

  Future<void> _restore() async {
    if (!await widget.onRestore!() || !mounted) return;
    setState(() {
      _restored = true;
      _restores++;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final connected = state != null && state.storyteller != false;
    return OpenBook.pages(
      title: 'Get started',
      left: [
        ?widget.notice,
        if (widget.onRestore != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('get-started-restore'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _restore,
              child: const Text('Already have a backup? Restore it'),
            ),
          ),
          if (_restored && state != null && state.storyteller == false)
            Semantics(
              liveRegion: true,
              child: const Text(
                'Keys are not in a backup. Connect your storyteller again.',
                key: Key('get-started-restored'),
              ),
            )
          else
            const Text('Provider keys are not in a backup.'),
        ],
        if (state == null)
          const LinearProgressIndicator(semanticsLabel: 'Checking your setup'),
        if (state != null && state.storyteller != null)
          _Item(
            key: const Key('get-started-storyteller'),
            title: 'Connect your storyteller',
            text: 'Choose the service and model that write your stories.',
            done: state.storyteller!,
            status: state.storyteller! ? 'Connected' : 'Not connected yet',
            actions: [
              state.storyteller!
                  ? OutlinedButton(
                      key: const Key('get-started-connect'),
                      onPressed: _connect,
                      child: const Text('Change'),
                    )
                  : FilledButton(
                      key: const Key('get-started-connect'),
                      onPressed: _connect,
                      child: const Text('Connect'),
                    ),
            ],
          ),
        if (state != null)
          _Item(
            key: const Key('get-started-story'),
            title: 'Start your first story',
            text:
                'Pick a ready-made story, bring your own character card, or '
                'write your own campaign.',
            done: state.story,
            status: state.story
                ? 'Done'
                : connected
                ? 'Ready when you are'
                : 'Connect your storyteller first',
            actions: [
              FilledButton(
                key: const Key('get-started-quests'),
                onPressed: connected ? widget.onStarterQuests : null,
                child: const Text('Starter quests'),
              ),
              OutlinedButton(
                key: const Key('get-started-card'),
                onPressed: connected ? widget.onOwnCard : null,
                child: const Text('Use my own character card'),
              ),
              OutlinedButton(
                key: const Key('get-started-campaign'),
                onPressed: connected ? widget.onOwnCampaign : null,
                child: const Text('Make my own campaign'),
              ),
            ],
          ),
      ],
      right: [
        if (state != null && widget.memory != null)
          Padding(
            key: const Key('get-started-memory'),
            padding: const EdgeInsets.only(top: StorybookSpacing.medium),
            child: Semantics(container: true, child: widget.memory),
          ),
        if (state != null && widget.voice != null)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.medium),
            child: Semantics(container: true, child: widget.voice),
          ),
        if (state != null && widget.comfort != null)
          Padding(
            key: ValueKey('get-started-comfort-$_restores'),
            padding: const EdgeInsets.only(top: StorybookSpacing.medium),
            child: Semantics(container: true, child: widget.comfort),
          ),
      ],
      footer: TextButton(
        key: const Key('get-started-explore'),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: widget.onExplore,
        child: const Text('Explore first'),
      ),
    );
  }
}

/// One setup item: what it is, whether it is done, and what to do.
class _Item extends StatelessWidget {
  const _Item({
    required this.title,
    required this.text,
    required this.done,
    required this.status,
    required this.actions,
    super.key,
  });

  final String title, text, status;
  final bool done;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: StorybookSpacing.medium),
      child: Semantics(
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
            Text(text, style: theme.textTheme.bodyMedium),
            const SizedBox(height: StorybookSpacing.small),
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    done ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 20,
                  ),
                ),
                const SizedBox(width: StorybookSpacing.small),
                Flexible(
                  child: Text(status, style: theme.textTheme.labelLarge),
                ),
              ],
            ),
            const SizedBox(height: StorybookSpacing.small),
            Wrap(
              spacing: StorybookSpacing.small,
              runSpacing: StorybookSpacing.small,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}
