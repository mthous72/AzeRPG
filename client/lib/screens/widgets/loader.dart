import 'package:material_ui/material_ui.dart';

import '../../theme/storybook_theme.dart';
import 'messages.dart';

/// The load, fail and retry state a page keeps for the data it shows (#707).
///
/// Mix it into a page's [State], then call [runLoad] from `initState` and
/// from every reload. The page reads [loaded], [loading] and [loadError] in
/// `build`, and shows [LoadFailure] when [loaded] is null.
///
/// Busy guard: a load started while another is running supersedes it. Only
/// the latest load's result is kept, so an older, slower one cannot
/// overwrite it, and [loading] stays true until the latest one finishes.
mixin LoaderState<W extends StatefulWidget, T> on State<W> {
  /// What the last load fetched, or null before it ends and after a failure.
  T? loaded;

  /// Whether a load is running. True from the start, so a page's first frame
  /// shows its spinner.
  bool loading = true;

  /// What went wrong with the last load, or null.
  String? loadError;

  int _generation = 0;

  /// Runs [fetch] and keeps its result. A failure clears [loaded] and sets
  /// [loadError] to what [describe] says. [onLoaded] runs with the result,
  /// inside the same `setState`, for a page that keeps more than [loaded].
  Future<void> runLoad(
    Future<T> Function() fetch, {
    required String Function(Object error) describe,
    void Function(T value)? onLoaded,
  }) async {
    final generation = ++_generation;
    setState(() => loading = true);
    try {
      final value = await fetch();
      if (!mounted || generation != _generation) return;
      setState(() {
        loaded = value;
        loadError = null;
        onLoaded?.call(value);
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        loaded = null;
        loadError = describe(error);
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() => loading = false);
      }
    }
  }
}

/// The spinner a page shows while its data loads.
class LoadingSpinner extends StatelessWidget {
  const LoadingSpinner({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// What a page shows when its data could not be loaded: the [message] and a
/// Try again button that calls [onRetry]. [errorKey] names the message for
/// tests. With [alignStart] the message and button sit at the left edge.
class LoadFailure extends StatelessWidget {
  const LoadFailure({
    required this.message,
    required this.onRetry,
    this.errorKey,
    this.alignStart = false,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;
  final Key? errorKey;
  final bool alignStart;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: alignStart
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center,
    children: [
      ErrorText(message, key: errorKey),
      const SizedBox(height: StorybookSpacing.medium),
      FilledButton(onPressed: onRetry, child: const Text('Try again')),
    ],
  );
}
