import 'package:material_ui/material_ui.dart';

import '../../theme/storybook_theme.dart';

/// The content of a Characters hub tab (#954) built from a page's open-book
/// content: [reload], when given, at the top end, then [children] in one scrolling
/// column.
Widget hubTabBody(Widget? reload, List<Widget> children) =>
    SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        StorybookSpacing.page,
        StorybookSpacing.small,
        StorybookSpacing.page,
        StorybookSpacing.page,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reload != null)
            Align(alignment: Alignment.centerRight, child: reload),
          ...children,
        ],
      ),
    );
