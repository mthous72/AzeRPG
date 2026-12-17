import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:azerpg_client/screens/widgets/loader.dart';

/// A page that loads a string through [fetch], to test the shared loader.
class _Page extends StatefulWidget {
  const _Page(this.fetch);

  final Future<String> Function() fetch;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> with LoaderState<_Page, String> {
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() =>
      runLoad(widget.fetch, describe: (error) => 'Failed: $error');

  @override
  Widget build(BuildContext context) => Scaffold(
    body: loading
        ? const LoadingSpinner()
        : loaded == null
        ? LoadFailure(
            message: loadError ?? '',
            errorKey: const Key('error'),
            onRetry: _load,
          )
        : Text(loaded!),
  );
}

void main() {
  testWidgets('shows a spinner, then the loaded value', (tester) async {
    final done = Completer<String>();
    await tester.pumpWidget(MaterialApp(home: _Page(() => done.future)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    done.complete('hello');
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('shows the failure and Try again loads it again', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: _Page(() async {
          calls++;
          if (calls == 1) throw StateError('down');
          return 'back';
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('error')), findsOneWidget);
    expect(find.textContaining('Failed:'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('back'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('the latest load wins over an older, slower one', (tester) async {
    final first = Completer<String>();
    final second = Completer<String>();
    final results = [first, second];
    await tester.pumpWidget(
      MaterialApp(home: _Page(() => results.removeAt(0).future)),
    );
    final state = tester.state<State>(find.byType(_Page)) as _PageState;
    unawaited(state._load());
    second.complete('new');
    await tester.pump();
    first.complete('old');
    await tester.pumpAndSettle();
    expect(find.text('new'), findsOneWidget);
    expect(find.text('old'), findsNothing);
  });

  testWidgets('a load that ends after the page is gone does not throw', (
    tester,
  ) async {
    final done = Completer<String>();
    await tester.pumpWidget(MaterialApp(home: _Page(() => done.future)));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    done.complete('late');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
