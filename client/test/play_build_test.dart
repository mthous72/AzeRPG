// The Google Play build (#251): its provider list and What's New are cut
// down, and a bundle that holds what Play may refuse is caught.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:azerpg_client/services/app_build.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/whats_new/whats_new.dart'
    hide whatsNewAsset;
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/play_build/play_build.dart' hide bundleProblems;
import '../tool/play_build/play_build.dart' as play show bundleProblems;
import '../tool/play_build/portrait_model.dart';

Uint8List _bundle(
  Map<String, List<int>> files, {
  List<int>? model = const [1, 2, 3],
}) {
  final archive = Archive();
  ({
    ...files,
    _model: ?model,
  }).forEach((name, bytes) => archive.addFile(ArchiveFile.bytes(name, bytes)));
  return ZipEncoder().encodeBytes(archive);
}

const _model = 'base/assets/flutter_assets/$portraitModelAsset';

/// The problems of a bundle whose portrait model is `[1, 2, 3]`.
List<String> bundleProblems(Uint8List bytes) =>
    play.bundleProblems(bytes, modelSha256: '${sha256.convert([1, 2, 3])}');

const _code = 'base/lib/arm64-v8a/libapp.so';

List<int> _twoByte(String text) => [
  for (final unit in text.codeUnits) ...[unit & 0xff, unit >> 8],
];

void main() {
  group('the provider list', () {
    final source = File(providersAsset).readAsStringSync();
    final cut = playProviders(source);

    test('loses only the models and providers named as unfiltered', () {
      Map<String, Set<String>> models(String json) => {
        for (final provider in (jsonDecode(json) as Map)['providers'] as List)
          (provider as Map)['id'] as String: {
            for (final model in provider['models'] as List)
              (model as Map)['id'] as String,
          },
      };
      final before = models(source);
      final after = models(cut);
      expect(before, contains('uncensoredlabs'));
      expect(before.keys.toSet().difference(after.keys.toSet()), {
        'uncensoredlabs',
      });
      expect(after['bf16'], isNotEmpty);
      for (final MapEntry(key: id, value: kept) in after.entries) {
        expect(
          before[id]!.difference(kept),
          everyElement(matches(RegExp('uncensored|abliterated'))),
          reason: id,
        );
      }
      for (final forbidden in forbiddenText) {
        expect(cut.toLowerCase(), isNot(contains(forbidden)));
      }
    });

    test('still loads in the app, with its attribution', () {
      final catalog = ProviderCatalog.fromJson(
        jsonDecode(cut) as Map<String, dynamic>,
      );
      expect(catalog.providers.length, greaterThan(20));
      expect(catalog.attribution, contains('CC BY 4.0'));
    });
  });

  test("What's New loses only the lines about Explicit mode", () {
    final source = File(whatsNewAsset).readAsStringSync();
    final before = parseWhatsNew(source);
    final after = parseWhatsNew(playWhatsNew(source));
    expect(after.map((r) => r.version), contains(appVersion));
    final lost = {for (final release in before) ...release.lines}
        .difference({for (final release in after) ...release.lines});
    expect(lost, isNotEmpty);
    expect(lost, everyElement(contains('Explicit mode')));
  });

  test('every forbidden text is still in what the Play build leaves out', () {
    // Reworded text would leave the search looking for nothing.
    final source = [
      for (final file in Directory('lib/explicit').listSync())
        (file as File).readAsStringSync(),
      File('lib/engine/src/content_limits.dart').readAsStringSync(),
      File('lib/services/updates/update_checker.dart').readAsStringSync(),
      File(providersAsset).readAsStringSync(),
    ].join('\n').replaceAll(RegExp(r"'\s*\n\s*'"), '').toLowerCase();
    for (final forbidden in forbiddenText) {
      expect(source, contains(forbidden));
    }
    expect(
      File('lib/screens/widgets/content_limits_editor.dart').readAsStringSync(),
      contains(expectedCode),
    );
  });

  group('the bundle check', () {
    const address = 'https://azerpg-reports.someone.workers.dev';
    final clean = utf8.encode('\x00$expectedCode\x00$address\x00');

    test('passes a clean bundle', () {
      expect(bundleProblems(_bundle({_code: clean})), isEmpty);
    });

    test('names the file and the text it finds, in any case', () {
      final problems = bundleProblems(
        _bundle({
          _code: [...clean, ...utf8.encode('HEAT is Intense: be')],
          'base/assets/list.json': utf8.encode('Kimi (Uncensored)'),
        }),
      );
      expect(problems, [
        '$_code: holds "heat is intense"',
        'base/assets/list.json: holds "uncensored"',
      ]);
    });

    test('finds text stored as two bytes a character', () {
      expect(
        bundleProblems(
          _bundle({
            _code: [...clean, ..._twoByte('Explicit mode \u2019')],
          }),
        ),
        ['$_code: holds "explicit mode"'],
      );
    });

    test('fails without an address for reports of replies', () {
      expect(bundleProblems(_bundle({_code: utf8.encode(expectedCode)})), [
        contains('has no address for reports'),
      ]);
    });

    test('fails without the model that checks portraits (#1372)', () {
      for (final model in [null, File(portraitModelAsset).readAsBytesSync()]) {
        expect(bundleProblems(_bundle({_code: clean}, model: model)), [
          contains('checks portraits'),
        ]);
      }
    });

    test('fails when the code cannot be searched or is not there', () {
      expect(
        bundleProblems(_bundle({_code: utf8.encode('scrambled')})),
        hasLength(1),
      );
      expect(
        bundleProblems(_bundle({'base/assets/a.txt': utf8.encode('a')})),
        hasLength(1),
      );
    });
  });

  group('the portrait model (#1372)', () {
    test('is in no other build', () {
      expect(File(portraitModelAsset).lengthSync(), lessThan(200));
    });

    /// A safetensors file of [tensors].
    Uint8List safetensors(Map<String, (List<int>, List<double>)> tensors) {
      final data = BytesBuilder();
      final header = utf8.encode(
        jsonEncode({
          '__metadata__': {'format': 'pt'},
          for (final MapEntry(:key, value: (shape, values)) in tensors.entries)
            key: {
              'dtype': 'F32',
              'shape': shape,
              'data_offsets': [
                data.length,
                (data..add(Float32List.fromList(values).buffer.asUint8List()))
                    .length,
              ],
            },
        }),
      );
      return Uint8List.fromList([
        header.length, 0, 0, 0, 0, 0, 0, 0, //
        ...header,
        ...data.takeBytes(),
      ]);
    }

    List<int> floats(List<double> values) =>
        Float32List.fromList(values).buffer.asUint8List();

    test('is the graph, then each weight under its name', () {
      final file = safetensors({
        'a.b': ([2], [1, -2]),
      });
      expect(joinWeights(Uint8List.fromList([9, 9]), file), [
        9, 9, //
        0x3a, 21, // ModelProto.graph
        0x2a, 19, // GraphProto.initializer
        0x08, 2, // the shape
        0x10, 1, // float
        0x42, 3, ...utf8.encode('a.b'),
        0x4a, 8, ...floats([1, -2]),
      ]);
    });

    test("keeps a linear layer's weights turned, from 0 to 255", () {
      final file = safetensors({
        'w': ([2, 3], [-1, 0, 1, 2, 3, 4]),
      });
      const scale = 5 / 255;
      expect(joinWeights(Uint8List(0), file), [
        0x3a, 53, //
        0x2a, 17, 0x08, 3, 0x08, 2, 0x10, 2, 0x42, 1, ...utf8.encode('w'),
        0x4a, 6, 0, 153, 51, 204, 102, 255, //
        0x2a, 17, 0x10, 1, 0x42, 7, ...utf8.encode('w.scale'),
        0x4a, 4, ...floats([scale]), //
        0x2a, 13, 0x10, 2, 0x42, 6, ...utf8.encode('w.zero'), 0x4a, 1, 51,
      ]);
    });

    test('keeps only the named tags of the last layer', () {
      final file = safetensors({
        'head.weight': ([3, 2], [1, 2, 3, 4, 5, 6]),
      });
      expect(joinWeights(Uint8List(0), file, tags: [2, 0]), [
        0x3a, 39, 0x2a, 37, 0x08, 2, 0x08, 2, 0x10, 1, //
        0x42, 11, ...utf8.encode('head.weight'),
        0x4a, 16, ...floats([5, 6, 1, 2]),
      ]);
    });

    test('has as many tags as its graph divides them into', () {
      // A Windows checkout ends its lines another way.
      final script = File('tool/play_build/make_portrait_graph.py')
          .readAsStringSync()
          .replaceAll('\r\n', '\n');
      expect(script, contains('EXPOSED = ${exposedTags.length} '));
      expect(
        script,
        contains('TAGS = ${exposedTags.length + underwearTags.length}\n'),
      );
    });

    test('refuses weights of another kind', () {
      final header = utf8.encode(
        '{"a":{"dtype":"F16","shape":[1],"data_offsets":[0,2]}}',
      );
      final file = Uint8List.fromList([
        header.length, 0, 0, 0, 0, 0, 0, 0, //
        ...header,
        1, 2,
      ]);
      expect(() => joinWeights(Uint8List(0), file), throwsFormatException);
    });
  });
}
