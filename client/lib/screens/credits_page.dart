// Credits and licenses on the open book (#371, #340): the app and every
// licence that ships with it, read from LicenseRegistry, with each package's
// licence text on its own page.
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../services/bundled_licenses.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';

/// The packages in [entries] with their licences, sorted by name without
/// case. An entry that names several packages is listed under each, as
/// Flutter's license page lists it.
List<(String, List<LicenseEntry>)> licensesByPackage(
    List<LicenseEntry> entries) {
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

/// Credits and licenses (#371): the app, its version, the bundled fonts and
/// art, and every package whose licence ships with it. Each package opens
/// its licence text on its own page.
class CreditsPage extends StatefulWidget {
  const CreditsPage(
      {required this.name,
      required this.version,
      required this.legalese,
      super.key});

  final String name, version, legalese;

  @override
  State<CreditsPage> createState() => _CreditsPageState();
}

class _CreditsPageState extends State<CreditsPage> {
  List<(String, List<LicenseEntry>)>? _packages;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final packages = _packages;
    // The bundled fonts and art first, in the order they are bundled, so
    // the legalese's "see their licenses below" holds on both layouts.
    final bundledNames = [
      for (final license in bundledLicenses) ...license.packages
    ];
    final all = packages ?? const <(String, List<LicenseEntry>)>[];
    final byName = {for (final p in all) p.$1: p};
    final bundled = [
      for (final name in bundledNames)
        if (byName[name] case final package?) package
    ];
    final others = [
      for (final p in all)
        if (!bundledNames.contains(p.$1)) p
    ];
    return OpenBook.pages(
      title: 'Credits and licenses',
      left: [
        Text(widget.name, style: textTheme.titleLarge),
        Text(widget.version),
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
          Semantics(
              header: true,
              child: Text('Packages', style: textTheme.titleMedium)),
          for (final (name, entries) in others) _PackageTile(name, entries),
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
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => LicenseTextPage(package: name, entries: entries),
      )),
    );
  }
}

/// One package's licence texts, flowing across the book's pages.
class LicenseTextPage extends StatefulWidget {
  const LicenseTextPage(
      {required this.package, required this.entries, super.key});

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
    _load();
  }

  /// Parses one entry per scheduled task, as Flutter's license page does,
  /// so a long licence does not freeze a frame.
  Future<void> _load() async {
    final parsed = <List<LicenseParagraph>>[];
    for (final entry in widget.entries) {
      parsed.add(await SchedulerBinding.instance.scheduleTask(
          () => entry.paragraphs.toList(), Priority.animation,
          debugLabel: 'License'));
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
          bottom: StorybookSpacing.small),
      child: Text(paragraph.text, style: style),
    );
  }
}
