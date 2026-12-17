import 'package:material_ui/material_ui.dart';

import '../../theme/storybook_theme.dart';

/// The shell of every searchable list dialog (#581): a heading, a search
/// field and a note that scroll with the list, so the dialog fits a phone at
/// large text (#340), then the lazy list and a footer.
class PickerDialogFrame extends StatelessWidget {
  const PickerDialogFrame({
    required this.title,
    required this.searchKey,
    required this.query,
    required this.onQueryChanged,
    required this.note,
    required this.itemCount,
    required this.itemBuilder,
    required this.noMatches,
    required this.footer,
    this.searchLabel = 'Search models',
    this.noMatchesText = 'No models match the search.',
    super.key,
  });

  final String title;

  /// The search field's label.
  final String searchLabel;

  /// Shown when the search left nothing.
  final String noMatchesText;

  /// Names the search field for tests.
  final Key searchKey;
  final TextEditingController query;
  final VoidCallback onQueryChanged;

  /// Shown under the search field.
  final Widget note;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Whether the search left nothing to show.
  final bool noMatches;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            StorybookSpacing.page,
            StorybookSpacing.page,
            StorybookSpacing.page,
            StorybookSpacing.small,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: CustomScrollView(
                  shrinkWrap: true,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: StorybookSpacing.medium),
                          TextField(
                            key: searchKey,
                            controller: query,
                            onChanged: (_) => onQueryChanged(),
                            decoration: InputDecoration(
                              labelText: searchLabel,
                              prefixIcon: const Icon(Icons.search),
                            ),
                          ),
                          const SizedBox(height: 4),
                          note,
                        ],
                      ),
                    ),
                    SliverList.builder(
                      itemCount: itemCount,
                      itemBuilder: itemBuilder,
                    ),
                    if (noMatches)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(StorybookSpacing.small),
                          child: Text(noMatchesText),
                        ),
                      ),
                  ],
                ),
              ),
              footer,
            ],
          ),
        ),
      ),
    );
  }
}

/// A section heading among a picker's rows (#787).
class _Heading {
  const _Heading(this.text);
  final String text;
}

/// A searchable list of [T]. Pops what a tile pops, or null when cancelled.
///
/// [search] returns the items that match the text typed; [tileBuilder] makes
/// a tile that pops its own result. [leadingRow] is an optional first row,
/// such as "Use the default model", shown whatever the search.
///
/// With [sectionOf], the list gets a heading wherever the section changes
/// (#787): it returns an item's section, or null for none. The items must
/// already be in section order, as [search] returns them. With [rebuildOn],
/// the list is made again when that changes, so a tile that changes what
/// [search] returns, such as a star, reorders it.
class SearchablePickerDialog<T> extends StatefulWidget {
  const SearchablePickerDialog({
    required this.title,
    required this.searchKey,
    required this.search,
    required this.tileBuilder,
    required this.note,
    this.leadingRow,
    this.sectionOf,
    this.rebuildOn,
    this.searchLabel = 'Search models',
    this.noMatchesText = 'No models match the search.',
    super.key,
  });

  final String title;
  final String searchLabel;
  final String noMatchesText;
  final Key searchKey;
  final List<T> Function(String query) search;
  final Widget Function(BuildContext context, T item) tileBuilder;
  final Widget note;
  final WidgetBuilder? leadingRow;
  final String? Function(T item)? sectionOf;
  final Listenable? rebuildOn;

  @override
  State<SearchablePickerDialog<T>> createState() =>
      _SearchablePickerDialogState<T>();
}

class _SearchablePickerDialogState<T> extends State<SearchablePickerDialog<T>> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rebuildOn = widget.rebuildOn;
    return rebuildOn == null
        ? _frame(context)
        : ListenableBuilder(
            listenable: rebuildOn,
            builder: (context, _) => _frame(context),
          );
  }

  Widget _frame(BuildContext context) {
    final matches = widget.search(_query.text);
    final leading = widget.leadingRow;
    final offset = leading == null ? 0 : 1;
    final sectionOf = widget.sectionOf;
    // Each row is a heading or an item.
    final rows = <Object?>[];
    String? current;
    for (final match in matches) {
      final section = sectionOf?.call(match);
      if (section != null && section != current) rows.add(_Heading(section));
      current = section;
      rows.add(match);
    }
    return PickerDialogFrame(
      title: widget.title,
      searchKey: widget.searchKey,
      searchLabel: widget.searchLabel,
      noMatchesText: widget.noMatchesText,
      query: _query,
      onQueryChanged: () => setState(() {}),
      note: widget.note,
      itemCount: rows.length + offset,
      itemBuilder: (context, index) {
        if (leading != null && index == 0) return leading(context);
        return switch (rows[index - offset]) {
          final _Heading heading => Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Semantics(
              header: true,
              child: Text(
                heading.text,
                key: Key('picker-heading-${heading.text}'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
          final Object? item => widget.tileBuilder(context, item as T),
        };
      },
      noMatches: matches.isEmpty,
      footer: Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }
}
