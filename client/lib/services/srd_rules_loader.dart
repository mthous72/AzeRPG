// Loads the bundled SRD 5.2.1 rules data for fifth edition character sheets
// (#406, ADR-012). See client/assets/srd/LICENSE.txt and CREDITS.md.
import 'dart:convert';

import 'package:flutter/services.dart';

import '../engine/engine.dart' show SrdRules;

/// Reads `assets/srd/srd-5.2.1.json` once and keeps the decoded rules.
class SrdRulesLoader {
  SrdRulesLoader({this._bundle});

  /// The app's loader: the asset is decoded at most once per run.
  static final shared = SrdRulesLoader();

  /// The bundled rules data.
  static const asset = 'assets/srd/srd-5.2.1.json';

  final AssetBundle? _bundle;
  Future<SrdRules>? _rules;

  SrdRules? _loaded;

  /// The rules. A failed load is not kept, so a later call tries again.
  Future<SrdRules> load() {
    // What is loaded is handed out anew: a finished future answers only in
    // the zone that made it, which a later widget test no longer runs.
    if (_loaded case final rules?) return Future.value(rules);
    return _rules ??= _load().then(
      (rules) => _loaded = rules,
      onError: (Object error, StackTrace stack) {
        _rules = null;
        Error.throwWithStackTrace(error, stack);
      },
    );
  }

  Future<SrdRules> _load() async {
    // Read as bytes: `loadString` decodes a file this size in another
    // isolate, which a widget test's clock never lets finish.
    final bytes = await (_bundle ?? rootBundle).load(asset);
    final text = utf8.decode(Uint8List.sublistView(bytes));
    return SrdRules.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
