// Loads the bundled SRD 5.2.1 rules data for fifth edition character sheets
// (#406, ADR-012). See client/assets/srd/LICENSE.txt and CREDITS.md.
import 'dart:convert';

import 'package:flutter/services.dart';

import '../engine/engine.dart' show SrdRules;

/// Reads `assets/srd/srd-5.2.1.json` once and keeps the decoded rules.
class SrdRulesLoader {
  SrdRulesLoader({AssetBundle? bundle}) : _bundle = bundle;

  /// The app's loader: the asset is decoded at most once per run.
  static final shared = SrdRulesLoader();

  /// The bundled rules data.
  static const asset = 'assets/srd/srd-5.2.1.json';

  final AssetBundle? _bundle;
  Future<SrdRules>? _rules;

  /// The rules. A failed load is not kept, so a later call tries again.
  Future<SrdRules> load() => _rules ??= _load().then((rules) => rules,
          onError: (Object error, StackTrace stack) {
        _rules = null;
        Error.throwWithStackTrace(error, stack);
      });

  Future<SrdRules> _load() async {
    final text = await (_bundle ?? rootBundle).loadString(asset);
    return SrdRules.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
