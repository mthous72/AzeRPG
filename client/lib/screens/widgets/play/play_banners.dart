import 'package:material_ui/material_ui.dart';

import '../../../services/campaigns/arc_service.dart' show ArcStage;
import '../../../services/campaigns/campaign_model_settings_service.dart';
import '../../../services/campaigns/default_models_service.dart';
import '../../../services/campaigns/level_up_service.dart';
import '../../../services/conversation/conversation_controller.dart';
import '../../../services/model_router.dart';
import '../../../theme/storybook_theme.dart';

/// A note on the page in place of a banner (#749): parchment with a thin
/// rule, an icon, the text and its actions under it. A live region when
/// [announce] is set, so a screen reader says it when it appears.
class PlayNote extends StatelessWidget {
  const PlayNote({
    super.key,
    required this.content,
    required this.actions,
    this.icon,
    this.announce = true,
  });

  final Widget content;
  final List<Widget> actions;
  final IconData? icon;

  /// Off where the text is announced another way, as a turn's error is by
  /// the story (#538).
  final bool announce;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: announce,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: StorybookSpacing.small,
          vertical: 4,
        ),
        padding: const EdgeInsets.fromLTRB(
          StorybookSpacing.medium,
          StorybookSpacing.small,
          StorybookSpacing.small,
          0,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          border: Border(
            left: BorderSide(color: colors.primary, width: 3),
            top: BorderSide(color: colors.outlineVariant),
            right: BorderSide(color: colors.outlineVariant),
            bottom: BorderSide(color: colors.outlineVariant),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon case final icon?) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(icon, size: 20, color: colors.primary),
                  ),
                  const SizedBox(width: StorybookSpacing.small),
                ],
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(fontStyle: FontStyle.italic),
                    child: content,
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(alignment: WrapAlignment.end, children: actions),
            ),
          ],
        ),
      ),
    );
  }
}

/// Says an OpenRouter campaign has no key saved, in direct mode (#323),
/// and opens the Providers page, where every key is kept (#449).
class ConnectBanner extends StatelessWidget {
  const ConnectBanner({super.key, required this.onOpenProviders});

  final VoidCallback onOpenProviders;

  @override
  Widget build(BuildContext context) => PlayNote(
    key: const Key('connect-openrouter'),
    icon: Icons.link_off,
    content: const Text(
      'This campaign plays through OpenRouter, and no OpenRouter key '
      'is saved. Nothing can happen in the story until you save one '
      'on the Providers page.',
    ),
    actions: [
      TextButton(
        key: const Key('connect-openrouter-providers'),
        onPressed: onOpenProviders,
        child: const Text('Open Providers'),
      ),
    ],
  );
}

/// Says the campaign's provider has no key saved, before any turn is
/// played, and offers to save one or to choose another provider (#446).
class ProviderKeyBanner extends StatelessWidget {
  const ProviderKeyBanner({
    super.key,
    required this.provider,
    required this.onOpenProviders,
    required this.onChooseModel,
    this.unknown = false,
  });

  final String provider;

  /// The provider is not on this device: a custom provider that was
  /// removed, or one an imported campaign names (#447).
  final bool unknown;
  final VoidCallback onOpenProviders;

  /// Opens the campaign's model choice; null hides it.
  final VoidCallback? onChooseModel;

  @override
  Widget build(BuildContext context) => PlayNote(
    key: const Key('connect-provider'),
    icon: Icons.link_off,
    content: Text(
      unknown
          ? 'This campaign plays through a provider that is not on this '
                'device ($provider). Nothing can happen in the story until '
                'you add it on the Providers page, or choose another '
                'provider for this campaign.'
          : 'This campaign plays through $provider, and no '
                '$provider key is saved. Nothing can happen in the story '
                'until you save one on the Providers page, or choose another '
                'provider for this campaign.',
    ),
    actions: [
      TextButton(
        key: const Key('connect-provider-page'),
        onPressed: onOpenProviders,
        child: const Text('Open Providers'),
      ),
      if (onChooseModel case final choose?)
        TextButton(
          key: const Key('connect-provider-choose'),
          onPressed: choose,
          child: const Text("Change this campaign's provider"),
        ),
    ],
  );
}

/// What this session's model requests have cost so far, as OpenRouter
/// reported it for the model each one used. An estimate: OpenRouter's own
/// activity page has the billed amounts. When the provider reports no cost,
/// only the requests and tokens (#442).
class SessionCostBar extends StatelessWidget {
  const SessionCostBar({
    super.key,
    required this.cost,
    this.costReported = true,
  });

  final SessionCost cost;

  /// Whether the campaign's provider reports a cost: OpenRouter does;
  /// others show tokens only, from the start (#442, #446).
  final bool costReported;

  @override
  Widget build(BuildContext context) {
    final model = cost.model;
    final style = Theme.of(context).textTheme.bodySmall;
    final summary = !costReported && cost.requests == 0
        ? 'Session usage: no requests yet'
        : cost.summary;
    return Tooltip(
      message: cost.hasCost && costReported
          ? 'An estimate from what OpenRouter reported for each request '
                'since this screen opened. Your OpenRouter activity page has '
                'the amounts billed.'
          : 'The text the provider counted for each request since this '
                'screen opened. It reported no cost.',
      child: Padding(
        key: const Key('session-cost'),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Row(
          children: [
            const Icon(Icons.payments_outlined, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                model == null ? summary : '$summary · $model',
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Says an offline build's narration is a placeholder (#323).
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
    child: Row(
      key: Key('offline-notice'),
      children: [
        Icon(Icons.cloud_off, size: 16),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            'Offline test build: turns are placeholder text, '
            'not a story. Release builds play through the provider you '
            'choose.',
          ),
        ),
      ],
    ),
  );
}

/// A thin bar under the story while the campaign loads or a turn plays, in
/// simple mode in place of the `Status:` line (#431). It takes the storybook
/// colours from the theme and says what is happening to screen readers.
class TurnProgress extends StatelessWidget {
  const TurnProgress({super.key, required this.loading});

  /// Whether the campaign is loading rather than a turn playing.
  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('turn-progress'),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: LinearProgressIndicator(
      semanticsLabel: loading ? 'Loading the campaign' : 'Playing the turn',
    ),
  );
}

/// The last error, with Retry (or reload when offline) and Dismiss.
class TurnErrorBanner extends StatelessWidget {
  const TurnErrorBanner({
    super.key,
    required this.controller,
    required this.onDismiss,
  });

  final ConversationController controller;

  /// Hides the error, and gives the action box back when the failed turn
  /// was not saved (#509).
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => PlayNote(
    icon: Icons.error_outline,
    // The story announces the error already (#538).
    announce: false,
    content: Text(controller.errorMessage ?? ''),
    actions: [
      TextButton(
        onPressed: controller.status == TurnStatus.offline
            ? controller.reload
            : controller.canRetry
            ? controller.retry
            : null,
        child: const Text('Retry'),
      ),
      TextButton(onPressed: onDismiss, child: const Text('Dismiss')),
    ],
  );
}

/// A suggestion for a stalled scene. It is advice only: the player may
/// follow it, ignore it or dismiss it, and it sends nothing by itself.
/// When [compact], Dismiss goes under the text, so the text keeps the
/// width on a phone (#424).
class PacingPromptCard extends StatelessWidget {
  const PacingPromptCard({
    super.key,
    required this.message,
    required this.onDismiss,
    this.compact = false,
  });

  final String message;
  final VoidCallback onDismiss;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dismiss = TextButton(
      key: const Key('pacing-dismiss'),
      onPressed: onDismiss,
      child: const Text('Dismiss'),
    );
    final text = Text('Suggestion: $message');
    return Padding(
      key: const Key('pacing-prompt'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: compact
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      text,
                      Align(alignment: Alignment.centerRight, child: dismiss),
                    ],
                  ),
                ),
              ],
            )
          : Row(
              children: [
                const Icon(Icons.lightbulb_outline),
                const SizedBox(width: 8),
                Expanded(child: text),
                dismiss,
              ],
            ),
    );
  }
}

/// Says the campaign's models differ from the default models (#510), with
/// Use my defaults, Keep and Don't ask for this campaign, and with
/// [onChange] Change model, which opens the Model section of the play
/// settings (#953). The buttons wrap under the text, so the text keeps the
/// width on a phone.
class DefaultModelsNotice extends StatelessWidget {
  const DefaultModelsNotice({
    super.key,
    required this.check,
    required this.onUse,
    required this.onKeep,
    required this.onDontAsk,
    this.onChange,
    this.compact = false,
  });

  final DefaultModelsCheck check;
  final VoidCallback? onChange;
  final VoidCallback onUse;
  final VoidCallback onKeep;
  final VoidCallback onDontAsk;
  final bool compact;

  /// One line per differing task.
  static String _line(ModelDifference difference) => switch (difference.task) {
    ModelTask.turns =>
      'This campaign uses ${difference.campaign}. '
          'Your default is ${difference.defaults}.',
    ModelTask.checks =>
      'Rules and dice: ${difference.campaign}; your default '
          'is ${difference.defaults}.',
    ModelTask.outline =>
      'Outline: ${difference.campaign}; your default '
          'is ${difference.defaults}.',
    ModelTask.characters =>
      'Character cards: ${difference.campaign}; '
          'your default is ${difference.defaults}.',
  };

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('model-defaults-notice'),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.tune),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [for (final d in check.differences) _line(d)].join('\n'),
                key: const Key('model-defaults-text'),
              ),
              Align(
                alignment: compact
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                      key: const Key('model-defaults-use'),
                      onPressed: onUse,
                      child: const Text('Use my defaults'),
                    ),
                    if (onChange case final change?)
                      TextButton(
                        key: const Key('model-defaults-change'),
                        onPressed: change,
                        child: const Text('Change model'),
                      ),
                    TextButton(
                      key: const Key('model-defaults-keep'),
                      onPressed: onKeep,
                      child: const Text('Keep'),
                    ),
                    TextButton(
                      key: const Key('model-defaults-dont-ask'),
                      onPressed: onDontAsk,
                      child: const Text("Don't ask for this campaign"),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Says the turn found a new place, and offers to put it on the map or to
/// skip it (#805). Adding a place inside a place that is only suggested adds
/// that place too, and the note says so.
class NewPlaceNote extends StatelessWidget {
  const NewPlaceNote({
    super.key,
    required this.name,
    required this.alsoAdds,
    required this.busy,
    required this.onAdd,
    required this.onSkip,
  });

  final String name;

  /// The names of the suggested places adding it adds as well.
  final List<String> alsoAdds;

  /// A turn is playing; the places must not change under it.
  final bool busy;
  final VoidCallback onAdd;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => PlayNote(
    icon: Icons.add_location_alt_outlined,
    content: Text(
      [
        'New place: $name.',
        if (alsoAdds.isNotEmpty)
          'It is inside ${_names(alsoAdds)}, which is added too.',
      ].join(' '),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : onAdd,
        child: Semantics(
          label: 'Add $name to the map',
          excludeSemantics: true,
          child: const Text('Add to map'),
        ),
      ),
      TextButton(
        onPressed: busy ? null : onSkip,
        child: Semantics(
          label: 'Skip $name',
          excludeSemantics: true,
          child: const Text('Skip'),
        ),
      ),
    ],
  );

  static String _names(List<String> names) => names.length < 2
      ? names.join()
      : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
}

/// Says the story finished an act and the player's character has earned a
/// level, and offers to take it in the sheet builder or to skip it (#572).
class LevelUpNote extends StatelessWidget {
  const LevelUpNote({
    super.key,
    required this.offer,
    required this.busy,
    required this.onLevelUp,
    required this.onSkip,
  });

  final LevelUpOffer offer;

  /// A turn is playing; the sheet it plays from must not change under it.
  final bool busy;
  final VoidCallback onLevelUp;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final name = offer.characterName.isEmpty
        ? 'Your character'
        : offer.characterName;
    return PlayNote(
      key: const Key('level-up-note'),
      icon: Icons.trending_up,
      content: Text(
        offer.byExperience
            ? '$name has ${offer.experience} XP, enough for level '
                  '${offer.newLevel}.'
            : 'The story finished ${offer.actTitle}. $name can reach '
                  'level ${offer.newLevel}.',
      ),
      actions: [
        TextButton(
          key: const Key('level-up-take'),
          onPressed: busy ? null : onLevelUp,
          child: const Text('Level up'),
        ),
        TextButton(
          key: const Key('level-up-skip'),
          onPressed: busy ? null : onSkip,
          child: const Text('Skip'),
        ),
      ],
    );
  }
}

/// The choice a finished relationship arc offers (#1156), and what became
/// of it.
class ArcEndNote extends StatelessWidget {
  const ArcEndNote({
    super.key,
    required this.stage,
    required this.busy,
    required this.writing,
    required this.onNewChapter,
    required this.onPlayOn,
    required this.onEnd,
  });

  final ArcStage stage;

  /// A turn is playing.
  final bool busy;

  /// The next chapter is being written.
  final bool writing;
  final VoidCallback onNewChapter;
  final VoidCallback onPlayOn;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final off = busy || writing;
    return PlayNote(
      key: const Key('arc-end-note'),
      icon: Icons.auto_stories_outlined,
      content: Text(
        writing
            ? 'Writing the next chapter…'
            : switch (stage) {
                ArcStage.offered =>
                  'This part of the story is complete. How should it go on?',
                ArcStage.endingNext => 'Your next turn tells the ending.',
                ArcStage.ended => 'The story has ended.',
              },
      ),
      actions: [
        if (stage != ArcStage.endingNext)
          TextButton(
            key: const Key('arc-new-chapter'),
            onPressed: off ? null : onNewChapter,
            child: const Text('New chapter'),
          ),
        if (stage != ArcStage.ended)
          TextButton(
            key: const Key('arc-play-on'),
            onPressed: off ? null : onPlayOn,
            child: const Text('Keep playing'),
          ),
        if (stage == ArcStage.offered)
          TextButton(
            key: const Key('arc-end'),
            onPressed: off ? null : onEnd,
            child: const Text('End the story'),
          ),
      ],
    );
  }
}
