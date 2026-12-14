import 'package:material_ui/material_ui.dart';

import '../../engine/src/content_limits.dart' show Heat;
import '../../services/settings/explicit_mode_store.dart';

/// The Explicit mode sub-menu of Content limits (#676): one switch, off by
/// default, and a line saying the model provider's own policies still
/// apply.
///
/// The first time it is turned on on this device, it asks for the 18+
/// confirmation ([ExplicitModeStore.question]); Cancel leaves it off. After
/// that it just turns on. It is only built when the build offers Explicit
/// mode: a build without it gets no [ExplicitModeStore].
class ExplicitModeSection extends StatefulWidget {
  const ExplicitModeSection({
    required this.store,
    required this.value,
    required this.onChanged,
    this.heat = Heat.defaultHeat,
    this.onHeatChanged,
    this.enabled = true,
    super.key,
  });

  /// This device's 18+ confirmation.
  final ExplicitModeStore store;

  /// Whether the campaign has Explicit mode on.
  final bool value;
  final ValueChanged<bool> onChanged;

  /// The campaign's heat level (#698), one of [Heat]'s values, and its
  /// change handler. With no handler the selector is not shown.
  final String heat;
  final ValueChanged<String>? onHeatChanged;
  final bool enabled;

  /// The line about what the app cannot control.
  static const providerNote = "Your model provider's own policies and filters "
      'still apply: some providers or models refuse explicit content.';

  @override
  State<ExplicitModeSection> createState() => _ExplicitModeSectionState();
}

class _ExplicitModeSectionState extends State<ExplicitModeSection> {
  bool _asking = false;

  Future<void> _turn(bool on) async {
    if (!on) {
      widget.onChanged(false);
      return;
    }
    setState(() => _asking = true);
    try {
      if (!await widget.store.isConfirmed()) {
        if (!mounted) return;
        final adult = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
                  title: const Text('Explicit mode'),
                  content: const Text(ExplicitModeStore.question),
                  actions: [
                    TextButton(
                        key: const Key('explicit-mode-cancel'),
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel')),
                    TextButton(
                        key: const Key('explicit-mode-confirm'),
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text("Yes, I'm 18+")),
                  ],
                ));
        if (adult != true || !mounted) return;
        await widget.store.confirm();
        if (!mounted) return;
      }
      widget.onChanged(true);
    } catch (_) {
      // An unreadable or unsaved answer leaves it off.
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
        key: const Key('explicit-mode-section'),
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        initiallyExpanded: widget.value,
        title: const Text('Explicit mode'),
        subtitle: Text(widget.value ? 'On' : 'Off'),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            key: const Key('content-limits-explicit-mode'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Explicit mode (18+)'),
            subtitle: Text(widget.value
                ? 'No explicitness, romance or limit settings are sent.'
                : 'For adults only.'),
            value: widget.value,
            onChanged: widget.enabled && !_asking ? _turn : null,
          ),
          if (widget.value && widget.onHeatChanged != null) ...[
            const Text('Heat'),
            const SizedBox(height: 4),
            SegmentedButton<String>(
              key: const Key('content-limits-heat'),
              segments: const [
                ButtonSegment(value: Heat.sensual, label: Text('Sensual')),
                ButtonSegment(value: Heat.explicit, label: Text('Explicit')),
                ButtonSegment(value: Heat.intense, label: Text('Intense')),
              ],
              selected: {widget.heat},
              onSelectionChanged: widget.enabled
                  ? (selection) => widget.onHeatChanged!(selection.single)
                  : null,
            ),
            const SizedBox(height: 8),
          ],
          Text(ExplicitModeSection.providerNote,
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
        ],
      );
}
