import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart'
    show
        ContentLimits,
        Explicitness,
        LimitHandling,
        SceneMember,
        maxAvoidedThemes;
import '../../services/settings/explicit_mode_store.dart';
import 'explicit_mode_section.dart';

/// Sets a campaign's content limits in a few taps: romance on or off, how
/// explicit scenes may be, themes to avoid, and what the story does when
/// the player goes past a limit. With [explicitMode], it also has the
/// Explicit mode sub-menu (#676), which while on takes the place of the
/// romance, explicitness and limit-handling choices.
class ContentLimitsEditor extends StatefulWidget {
  const ContentLimitsEditor({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.explicitMode,
    this.missingAges = const [],
    this.onAddAge,
    super.key,
  });

  final ContentLimits value;
  final ValueChanged<ContentLimits> onChanged;
  final bool enabled;

  /// This device's 18+ confirmation, in a build that offers Explicit mode.
  /// Null hides the sub-menu.
  final ExplicitModeStore? explicitMode;

  /// The characters with no age, which keeps Explicit mode off (#1049).
  final List<SceneMember> missingAges;

  /// Opens one of [missingAges] to add their age; null offers no button.
  final ValueChanged<SceneMember>? onAddAge;

  @override
  State<ContentLimitsEditor> createState() => _ContentLimitsEditorState();
}

class _ContentLimitsEditorState extends State<ContentLimitsEditor> {
  final _theme = TextEditingController();

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  void _addTheme() {
    final theme = _theme.text.trim();
    if (theme.isEmpty) return;
    _theme.clear();
    widget.onChanged(
      widget.value.copyWith(
        avoidedThemes: [...widget.value.avoidedThemes, theme],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final limits = widget.value;
    final enabled = widget.enabled;
    final small = Theme.of(context).textTheme.bodySmall;
    final full = limits.avoidedThemes.length >= maxAvoidedThemes;
    final explicitStore = widget.explicitMode;
    final explicit = explicitStore != null && limits.explicitMode;
    return Semantics(
      container: true,
      label: 'Content limits',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (explicitStore != null)
            ExplicitModeSection(
              store: explicitStore,
              value: limits.explicitMode,
              enabled: enabled,
              onChanged: (on) =>
                  widget.onChanged(limits.copyWith(explicitMode: on)),
              heat: limits.heat,
              onHeatChanged: (heat) =>
                  widget.onChanged(limits.copyWith(heat: heat)),
            ),
          if (explicit) ...[
            const Text(
              'Explicit mode is on',
              key: Key('content-limits-explicit-on'),
            ),
            if (widget.missingAges.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Explicit mode starts once every character has an age. Add one '
                'for:',
                key: Key('content-limits-missing-ages'),
              ),
              for (final member in widget.missingAges)
                Row(
                  children: [
                    Expanded(child: Text(member.name)),
                    if (widget.onAddAge case final add?)
                      TextButton(
                        key: Key('content-limits-add-age-${member.id}'),
                        onPressed: enabled ? () => add(member) : null,
                        child: const Text('Add age'),
                      ),
                  ],
                ),
            ],
            const SizedBox(height: 12),
          ] else
            SwitchListTile(
              key: const Key('content-limits-romance'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Romance'),
              subtitle: Text(
                limits.romance
                    ? 'Romance may be part of the story.'
                    : 'Relationships stay non-romantic.',
              ),
              value: limits.romance,
              onChanged: enabled
                  ? (on) => widget.onChanged(limits.copyWith(romance: on))
                  : null,
            ),
          if (!explicit && limits.romance) ...[
            const Text('How explicit'),
            const SizedBox(height: 4),
            SegmentedButton<String>(
              key: const Key('content-limits-explicitness'),
              segments: const [
                ButtonSegment(
                  value: Explicitness.fadeToBlack,
                  label: Text('Fade to black'),
                ),
                ButtonSegment(
                  value: Explicitness.suggestive,
                  label: Text('Suggestive'),
                ),
              ],
              selected: {limits.explicitness},
              onSelectionChanged: enabled
                  ? (selection) => widget.onChanged(
                      limits.copyWith(explicitness: selection.single),
                    )
                  : null,
            ),
            const SizedBox(height: 12),
          ],
          const Text('Themes to avoid'),
          Wrap(
            spacing: 8,
            children: [
              for (final (index, theme) in limits.avoidedThemes.indexed)
                InputChip(
                  key: Key('content-limits-theme-$index'),
                  label: Text(theme),
                  onDeleted: enabled
                      ? () => widget.onChanged(
                          limits.copyWith(
                            avoidedThemes: [
                              for (final (i, kept)
                                  in limits.avoidedThemes.indexed)
                                if (i != index) kept,
                            ],
                          ),
                        )
                      : null,
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('content-limits-theme'),
                  controller: _theme,
                  enabled: enabled && !full,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: full ? 'No more themes' : 'Add a theme',
                  ),
                  onSubmitted: (_) => _addTheme(),
                ),
              ),
              IconButton(
                key: const Key('content-limits-add-theme'),
                tooltip: 'Add theme',
                icon: const Icon(Icons.add),
                onPressed: enabled && !full ? _addTheme : null,
              ),
            ],
          ),
          if (!explicit) ...[
            const Text('If a limit is reached'),
            const SizedBox(height: 4),
            SegmentedButton<String>(
              key: const Key('content-limits-handling'),
              segments: const [
                ButtonSegment(
                  value: LimitHandling.steer,
                  label: Text('Steer away'),
                ),
                ButtonSegment(
                  value: LimitHandling.stepOut,
                  label: Text('Step out'),
                ),
              ],
              selected: {limits.handling},
              onSelectionChanged: enabled
                  ? (selection) => widget.onChanged(
                      limits.copyWith(handling: selection.single),
                    )
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              limits.handling == LimitHandling.stepOut
                  ? 'The narrator stops the story and says so.'
                  : 'The story turns away, in character.',
              style: small,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Romantic or sexual content is only ever allowed between adult '
            'characters, whatever these settings say.',
            style: small,
          ),
        ],
      ),
    );
  }
}
