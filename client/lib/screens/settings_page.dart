// The Settings screen (#951, merge 2 of #938, step 4 of #934): the app's
// settings that used to sit in the home Tools menu, and what's new.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/memory/meaning_search.dart';
import 'widgets/meaning_memory_settings.dart';
import '../services/settings/advanced_features_store.dart';
import '../services/settings/first_use_store.dart';
import '../services/settings/startup_mode_store.dart';
import '../services/settings/theme_choice_store.dart';
import '../services/usage/usage_log.dart';
import '../services/updates/automatic_update_check.dart';
import '../services/whats_new/whats_new.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'usage_log_page.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/messages.dart';
import 'widgets/new_dot.dart';
import 'widgets/usage_log_notice.dart';
import 'widgets/whats_new_card.dart';

/// The theme choices, in menu order (#466).
const _themeChoices = [
  (ThemeMode.system, 'Follow system'),
  (ThemeMode.light, 'Storybook'),
  (ThemeMode.dark, 'Candlelight'),
];

/// The start-up choices, in menu order (#789).
const _startupChoices = [
  (StartupMode.ask, 'Same as last time'),
  (StartupMode.simple, 'Always Simple'),
  (StartupMode.advanced, 'Always Advanced'),
];

/// Theme, Start-up mode, Advanced features, Check for updates automatically
/// and the last few releases' what's-new lines. Each setting is read from its
/// store, so the page follows a change (ADR-019); the home screen owns how a
/// change is saved and what is said when saving fails.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.theme,
    required this.onThemeChanged,
    required this.advancedFeatures,
    required this.onAdvancedChanged,
    required this.startupMode,
    required this.onStartupModeChanged,
    required this.automaticUpdates,
    required this.onAutomaticUpdatesChanged,
    required this.firstUse,
    required this.releases,
    required this.usageLog,
    this.meaningMemory,
    super.key,
  });

  final ThemeChoiceStore theme;
  final ValueChanged<ThemeMode> onThemeChanged;
  final AdvancedFeaturesStore advancedFeatures;
  final ValueChanged<bool> onAdvancedChanged;
  final StartupModeStore startupMode;
  final ValueChanged<StartupMode> onStartupModeChanged;

  /// Hidden on a build that does not check for updates.
  final AutomaticUpdateCheck automaticUpdates;
  final ValueChanged<bool> onAutomaticUpdatesChanged;

  /// Which items are new (#937).
  final FirstUseStore firstUse;

  /// Loads the bundled releases.
  final Future<List<WhatsNewRelease>> Function() releases;

  /// The usage log (#967): its switch, its paths and its delete button.
  final UsageLogStore usageLog;

  /// The model that finds memories by meaning (#1088); null hides it.
  final MeaningSearch? meaningMemory;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void dispose() {
    // The dots in here stay for this visit and clear once it ends. A
    // microtask: the tree is locked while this page leaves it, and marking
    // one opened notifies the home screen's dots.
    final store = widget.firstUse;
    scheduleMicrotask(() {
      for (final id in NewDotIds.inSettings) {
        unawaited(store.markOpened(id));
      }
    });
    super.dispose();
  }

  void _usageChanged(bool on) {
    unawaited(
      widget.usageLog.setEnabled(on).catchError((Object _) {
        if (mounted) {
          context.showMessage(
            'The usage log choice could not be saved. '
            'It applies until AzeRPG closes.',
          );
        }
      }),
    );
  }

  Future<void> _deleteUsage() async {
    final yes = await confirm(
      context,
      dialogKey: const ValueKey('delete-usage-log'),
      title: 'Delete the usage log?',
      message:
          'Everything recorded so far is removed. '
          'Recording goes on if it is on.',
      confirmLabel: 'Delete',
      confirmKey: const Key('usage-log-delete-confirm'),
    );
    if (!yes) return;
    await widget.usageLog.deleteLog();
    if (mounted) context.showMessage('The usage log was deleted.');
  }

  Widget _dotted(String id, String label) =>
      NewDot(store: widget.firstUse, id: id, child: Text(label));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.theme,
        widget.advancedFeatures,
        widget.startupMode,
        widget.automaticUpdates,
        widget.usageLog,
      ]),
      builder: (context, _) => OpenBook.pages(
        title: 'Settings',
        left: [
          Text('Appearance', style: text.titleMedium),
          RadioGroup<ThemeMode>(
            groupValue: widget.theme.mode,
            onChanged: (mode) {
              if (mode != null) widget.onThemeChanged(mode);
            },
            child: Column(
              key: const Key('theme-menu'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _dotted(NewDotIds.settingsTheme, 'Theme'),
                ),
                for (final (mode, label) in _themeChoices)
                  RadioListTile<ThemeMode>(
                    key: Key('theme-${mode.name}'),
                    value: mode,
                    title: Text(label),
                  ),
              ],
            ),
          ),
          const SizedBox(height: StorybookSpacing.small),
          Text('Mode', style: text.titleMedium),
          SwitchListTile(
            key: const Key('advanced-features'),
            value: widget.advancedFeatures.isOn,
            onChanged: widget.onAdvancedChanged,
            title: _dotted(NewDotIds.settingsAdvanced, 'Advanced features'),
            subtitle: const Text('Off is Simple mode, on is Advanced mode.'),
          ),
          RadioGroup<StartupMode>(
            groupValue: widget.startupMode.mode,
            onChanged: (mode) {
              if (mode != null) widget.onStartupModeChanged(mode);
            },
            child: Column(
              key: const Key('startup-mode-menu'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _dotted(NewDotIds.settingsStartup, 'Start-up mode'),
                ),
                for (final (mode, label) in _startupChoices)
                  RadioListTile<StartupMode>(
                    key: Key('startup-mode-${mode.name}'),
                    value: mode,
                    title: Text(label),
                  ),
              ],
            ),
          ),
          if (widget.automaticUpdates.available) ...[
            const SizedBox(height: StorybookSpacing.small),
            Text('Updates', style: text.titleMedium),
            SwitchListTile(
              key: const Key('automatic-updates'),
              value: widget.automaticUpdates.automatic,
              onChanged: widget.onAutomaticUpdatesChanged,
              title: _dotted(
                NewDotIds.settingsUpdates,
                'Check for updates automatically',
              ),
            ),
          ],
          if (widget.meaningMemory case final search?) ...[
            const SizedBox(height: StorybookSpacing.small),
            MeaningMemorySettings(search: search),
          ],
          const SizedBox(height: StorybookSpacing.small),
          UsageLogSettings(
            log: widget.usageLog,
            onChanged: _usageChanged,
            onDelete: () => unawaited(_deleteUsage()),
            onOpenPaths: () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => UsageLogPage(log: widget.usageLog),
                ),
              ),
            ),
          ),
        ],
        right: [
          Padding(
            padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
            child: _dotted(NewDotIds.settingsWhatsNew, "What's new"),
          ),
          WhatsNewReleases(releases: widget.releases),
        ],
      ),
    );
  }
}
