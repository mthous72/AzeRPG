/// What a Google Play build may not hold (#251), and how its bundled lists
/// are cut down. Used by `prepare_assets.dart` and `check_bundle.dart`, which
/// tools/check.ps1 -Play runs, and checked by `test/play_build_test.dart`.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:azerpg_client/services/model_names.dart';
import 'package:crypto/crypto.dart';

import 'portrait_model.dart' show portraitModelSha256;

const providersAsset = 'assets/providers/free-providers.json';
const whatsNewAsset = 'assets/whats_new/whats_new.json';
const portraitModelAsset = 'assets/portrait_check/model.onnx';

final _explicitFeature = RegExp(
  'explicit mode|heat level|nsfw',
  caseSensitive: false,
);

/// [source] (the provider list) without models named as unfiltered, without
/// providers named so, and without providers left with no model.
String playProviders(String source) {
  final catalog = jsonDecode(source) as Map<String, dynamic>;
  final providers = [
    for (final provider
        in (catalog['providers'] as List).cast<Map<String, dynamic>>())
      if (!namedAsUnfiltered('${provider['id']} ${provider['name']}'))
        {
          ...provider,
          'models': [
            for (final model
                in (provider['models'] as List).cast<Map<String, dynamic>>())
              if (!namedAsUnfiltered('${model['id']} ${model['name']}')) model,
          ],
        },
  ];
  catalog['providers'] = [
    for (final provider in providers)
      if ((provider['models']! as List).isNotEmpty) provider,
  ];
  return '${const JsonEncoder.withIndent(' ').convert(catalog)}\n';
}

/// [source] (the What's New lines) without the lines about Explicit mode, and
/// without releases left with no line.
String playWhatsNew(String source) {
  final notes = jsonDecode(source) as Map<String, dynamic>;
  notes['releases'] = [
    for (final release
        in (notes['releases'] as List).cast<Map<String, dynamic>>())
      if ([
            for (final line in release['lines'] as List)
              if (!_explicitFeature.hasMatch('$line')) line,
          ]
          case final lines when lines.isNotEmpty)
        {...release, 'lines': lines},
  ];
  return '${const JsonEncoder.withIndent('  ').convert(notes)}\n';
}

/// Text a Play build must not hold, in any letter case.
const forbiddenText = [
  // lib/explicit/: the heat text, the switch, the notices and the picker.
  'write intimate scenes in full',
  'heat is sensual',
  'heat is explicit',
  'heat is intense',
  'dirty talk',
  'for adults only',
  'explicit mode',
  'fallback when a model refuses',
  // What a Suggestive campaign is told: this build always fades to black.
  'near-touches',
  // The bundled lists.
  'uncensored',
  'abliterated',
  // The direct downloads, which have Explicit mode.
  'github.com/mthous72/azerpg/releases',
];

/// Text every build holds in its compiled code. Not finding it means the
/// search cannot read the code, so finding nothing forbidden proves nothing.
const expectedCode = 'Themes to avoid';

/// Where the app sends reports of replies, as the Worker in
/// tools/report_worker is named. Google Play requires that a reply can be
/// reported from inside the app (#656), so a bundle without it is refused.
final reportAddressPattern = RegExp(
  r'https://azerpg-reports\.[a-z0-9-]+\.workers\.dev',
);

/// What is wrong with the app bundle or APK [bytes]; empty when it may go to
/// Google Play. [modelSha256] is the portrait check's model (#1372), without
/// which the app would keep no portraits.
List<String> bundleProblems(
  Uint8List bytes, {
  String modelSha256 = portraitModelSha256,
}) {
  final problems = <String>[];
  var code = 0;
  var model = false;
  for (final file in ZipDecoder().decodeBytes(bytes)) {
    if (!file.isFile) continue;
    final content = file.readBytes();
    if (content == null) {
      problems.add('${file.name}: could not be read');
      continue;
    }
    if (file.name.endsWith('/$portraitModelAsset')) {
      model = '${sha256.convert(content)}' == modelSha256;
      continue;
    }
    final text = _searchable(content);
    for (final forbidden in forbiddenText) {
      if (text.any((form) => form.contains(forbidden))) {
        problems.add('${file.name}: holds "$forbidden"');
      }
    }
    if (file.name.endsWith('/libapp.so')) {
      code++;
      if (!text.any((form) => form.contains(expectedCode.toLowerCase()))) {
        problems.add('${file.name}: its text could not be searched');
      } else if (!text.any(reportAddressPattern.hasMatch)) {
        problems.add(
          '${file.name}: has no address for reports of replies (see '
          'tools/report_worker/README.md)',
        );
      }
    }
  }
  if (!model) problems.add('The model that checks portraits is not in it');
  if (code == 0) problems.add('No compiled app code (libapp.so) was found');
  return problems;
}

/// [bytes] as lower-case text, one character a byte, and again without zero
/// bytes: Dart stores a string with any character past Latin-1 (such as a
/// curly quote) as two bytes a character.
List<String> _searchable(Uint8List bytes) => [
  latin1.decode(bytes).toLowerCase(),
  latin1
      .decode(
        Uint8List.fromList([
          for (final b in bytes)
            if (b != 0) b,
        ]),
      )
      .toLowerCase(),
];
