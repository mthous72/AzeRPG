// Credits and licenses on the open book (#371, #340): the app and every
// licence that ships with it, read from LicenseRegistry, with each package's
// licence text on its own page.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/bundled_licenses.dart';
import '../services/updates/update_checker.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/link_opener.dart';
import 'widgets/messages.dart';
import 'widgets/update_dialog.dart';

/// The app's license notice (#662), beside its name and version.
const appLicenseNotice =
    'AzeRPG is free software under the GNU AGPL-3.0. '
    'Copyright (C) 2026 the AzeRPG authors.';

/// The developer's Ko-fi page, for a player who wants to give something.
/// A gift unlocks nothing in the app: that is what keeps the link within
/// Google Play's payments policy (a tip that grants no digital content).
const supportUrl = 'https://ko-fi.com/mhou7272';

/// The packages in [entries] with their licences, sorted by name without
/// case. An entry that names several packages is listed under each, as
/// Flutter's license page lists it.
List<(String, List<LicenseEntry>)> licensesByPackage(
  List<LicenseEntry> entries,
) {
  final byPackage = <String, List<LicenseEntry>>{};
  for (final entry in entries) {
    for (final package in entry.packages) {
      byPackage.putIfAbsent(package, () => []).add(entry);
    }
  }
  final names = byPackage.keys.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return [for (final name in names) (name, byPackage[name]!)];
}

/// Credits and licenses (#371): the app, its version, its own license
/// (AGPL-3.0, #662) with a link to its source, the bundled fonts and art,
/// and every package whose licence ships with it. Each package opens its
/// licence text on its own page.
class CreditsPage extends StatefulWidget {
  const CreditsPage({
    required this.name,
    required this.version,
    required this.legalese,
    this.openLink = openLinkExternally,
    this.updateChecker,
    this.onBackUp,
    super.key,
  });

  final String name, version, legalese;

  /// Opens the source and support links. Tests pass a fake.
  final LinkOpener openLink;

  /// Checks for updates (#775). Without one, or when it is off (a
  /// development build), the page has no Check for updates, but still
  /// links to the releases page.
  final UpdateChecker? updateChecker;

  /// Back up everything, offered in the update dialog.
  final VoidCallback? onBackUp;

  @override
  State<CreditsPage> createState() => _CreditsPageState();
}

class _CreditsPageState extends State<CreditsPage> {
  List<(String, List<LicenseEntry>)>? _packages;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final entries = await LicenseRegistry.licenses.toList();
      if (mounted) setState(() => _packages = licensesByPackage(entries));
    } catch (error) {
      debugPrint('licenses failed to load: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _open(String url) async {
    if (await widget.openLink(Uri.parse(url))) return;
    // No browser could take it: the player can still paste it in one.
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      context.showMessage(
        'The link could not be opened. It was copied: paste it in your '
        'browser.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final packages = _packages;
    // The bundled fonts and art first, in the order they are bundled, so
    // the legalese's "see their licenses below" holds on both layouts.
    final bundledNames = [
      for (final license in bundledLicenses) ...license.packages,
    ];
    final all = packages ?? const <(String, List<LicenseEntry>)>[];
    final byName = {for (final p in all) p.$1: p};
    final bundled = [for (final name in bundledNames) ?byName[name]];
    final others = [
      for (final p in all)
        if (!bundledNames.contains(p.$1)) p,
    ];
    return OpenBook.pages(
      title: 'Credits and licenses',
      left: [
        Text(widget.name, style: textTheme.titleLarge),
        Text(widget.version),
        if (widget.updateChecker case final checker? when checker.enabled)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('credits-check-for-updates'),
              onPressed: () => unawaited(
                checkForUpdates(
                  context,
                  checker: checker,
                  openLink: widget.openLink,
                  onBackUp: widget.onBackUp,
                ),
              ),
              icon: const Icon(Icons.system_update_alt),
              label: const Text('Check for updates'),
            ),
          ),
        // Empty in a Google Play build, which Play updates itself (#251).
        if (widget.updateChecker?.releasesPage ?? releasesPageUrl case final url
            when url.isNotEmpty)
          ReleasesPageLink(url: url, openLink: widget.openLink),
        const SizedBox(height: StorybookSpacing.small),
        const Text(appLicenseNotice),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('credits-source-link'),
            onPressed: () => unawaited(_open(appSourceUrl)),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Source code at github.com/mthous72/AzeRPG'),
          ),
        ),
        const SizedBox(height: StorybookSpacing.small),
        const Text(
          'AzeRPG is free, and a gift unlocks nothing. If you enjoy it and '
          'want to give something, thank you.',
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('credits-support-link'),
            onPressed: () => unawaited(_open(supportUrl)),
            icon: const Icon(Icons.coffee),
            label: const Text('Buy me a coffee on Ko-fi'),
          ),
        ),
        const SizedBox(height: StorybookSpacing.small),
        Text(widget.legalese),
        const SizedBox(height: StorybookSpacing.page),
        if (_failed)
          const ErrorText('The licenses could not be loaded.')
        else if (packages == null)
          const Center(child: CircularProgressIndicator())
        else
          for (final (name, entries) in bundled) _PackageTile(name, entries),
      ],
      right: [
        if (others.isNotEmpty) ...[
          // Collapsed until asked: the list is long (every package the app
          // uses), and the bundled licences are already on the left page.
          ExpansionTile(
            key: const Key('credits-packages'),
            title: Semantics(
              header: true,
              child: Text('Packages', style: textTheme.titleMedium),
            ),
            subtitle: Text('${others.length} packages'),
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            children: [
              for (final (name, entries) in others) _PackageTile(name, entries),
            ],
          ),
        ],
      ],
    );
  }
}

/// A package in the credits list; opens its licence text.
class _PackageTile extends StatelessWidget {
  const _PackageTile(this.name, this.entries);

  final String name;
  final List<LicenseEntry> entries;

  @override
  Widget build(BuildContext context) {
    final count = entries.length;
    return ListTile(
      key: Key('credits-package-$name'),
      title: Text(name),
      subtitle: Text(count == 1 ? '1 license' : '$count licenses'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LicenseTextPage(package: name, entries: entries),
        ),
      ),
    );
  }
}

/// One package's licence texts, flowing across the book's pages.
class LicenseTextPage extends StatefulWidget {
  const LicenseTextPage({
    required this.package,
    required this.entries,
    super.key,
  });

  final String package;
  final List<LicenseEntry> entries;

  @override
  State<LicenseTextPage> createState() => _LicenseTextPageState();
}

class _LicenseTextPageState extends State<LicenseTextPage> {
  List<List<LicenseParagraph>>? _paragraphs;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Parses one entry per scheduled task, as Flutter's license page does,
  /// so a long licence does not freeze a frame.
  Future<void> _load() async {
    final parsed = <List<LicenseParagraph>>[];
    for (final entry in widget.entries) {
      parsed.add(
        await SchedulerBinding.instance.scheduleTask(
          () => entry.paragraphs.toList(),
          Priority.animation,
          debugLabel: 'License',
        ),
      );
      if (!mounted) return;
    }
    setState(() => _paragraphs = parsed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paragraphs = _paragraphs;
    return OpenBook.flow(
      title: widget.package,
      children: paragraphs == null
          ? const [Center(child: CircularProgressIndicator())]
          : [
              for (final (index, entry) in paragraphs.indexed) ...[
                if (index > 0) Divider(color: theme.colorScheme.outlineVariant),
                for (final paragraph in entry) _paragraph(theme, paragraph),
              ],
            ],
    );
  }

  /// One paragraph of licence text, in the body face (never one big Text).
  static Widget _paragraph(ThemeData theme, LicenseParagraph paragraph) {
    final style = theme.textTheme.bodyMedium;
    if (paragraph.indent == LicenseParagraph.centeredIndent) {
      return Padding(
        padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
        child: Text(paragraph.text, style: style, textAlign: TextAlign.center),
      );
    }
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: StorybookSpacing.page * paragraph.indent,
        bottom: StorybookSpacing.small,
      ),
      child: Text(paragraph.text, style: style),
    );
  }
}
