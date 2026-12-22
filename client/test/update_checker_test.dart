import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/updates/update_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _releases = 'https://github.com/mthous72/AzeRPG/releases';

Map<String, dynamic> _release(
  String tag,
  String commit, {
  String published = '2026-12-10T10:00:00Z',
  bool draft = false,
  List<String>? files,
}) {
  final names =
      files ??
      [
        'azerpg-android-$commit.apk',
        'azerpg-android-$commit.aab',
        'azerpg-windows-setup-$commit.exe',
        'azerpg-windows-$commit.zip',
        'azerpg-linux-$commit.tar.gz',
      ];
  return {
    'tag_name': tag,
    'name': 'Release $tag',
    'body': 'Notes for $tag',
    'draft': draft,
    'prerelease': true,
    'published_at': published,
    'html_url': '$_releases/tag/$tag',
    'assets': [
      for (final n in names)
        {'name': n, 'browser_download_url': '$_releases/download/$tag/$n'},
    ],
  };
}

/// A fake GitHub: [releases] for the list, [compare] (a status) for compare.
class _Github {
  _Github({this.releases, this.compare = 'ahead'});

  Object? releases;
  String compare;
  final requests = <http.Request>[];

  MockClient get client => MockClient((request) async {
    requests.add(request);
    if (request.url.path.endsWith('/releases')) {
      return http.Response(jsonEncode(releases), 200);
    }
    if (request.url.path.contains('/compare/')) {
      return http.Response(jsonEncode({'status': compare}), 200);
    }
    return http.Response('', 404);
  });
}

UpdateChecker _checker(
  http.Client client, {
  String build = 'aaaaaaa',
  String channel = 'main-pre',
  UpdatePlatform platform = UpdatePlatform.android,
  List<String> abis = const ['arm64-v8a', 'armeabi-v7a', 'armeabi'],
}) => UpdateChecker(
  client: client,
  supportedAbis: () async => abis,
  build: build,
  channel: channel,
  platform: platform,
);

void main() {
  test('the releases page is the default link', () {
    expect(releasesPageUrl, _releases);
  });

  group('a newer release', () {
    final newer = [
      _release('main-pre.3', 'ccccccc', published: '2026-12-12T10:00:00Z'),
      _release('main-pre.2', 'bbbbbbb', published: '2026-12-11T10:00:00Z'),
    ];

    for (final (platform, file) in [
      (UpdatePlatform.android, 'azerpg-android-ccccccc.apk'),
      (UpdatePlatform.windows, 'azerpg-windows-setup-ccccccc.exe'),
      (UpdatePlatform.linux, 'azerpg-linux-ccccccc.tar.gz'),
    ]) {
      test('links ${platform.name} to its file', () async {
        final github = _Github(releases: newer);
        final result = await _checker(
          github.client,
          platform: platform,
        ).check();
        expect(result, isA<UpdateAvailable>());
        final update = result as UpdateAvailable;
        expect(update.tag, 'main-pre.3');
        expect(update.downloadUrl, '$_releases/download/main-pre.3/$file');
        expect(update.releaseUrl, '$_releases/tag/main-pre.3');
        expect(update.notes, 'Notes for main-pre.3');
        expect(update.publishedAt, DateTime.utc(2026, 12, 12, 10));
        expect(update.diverged, isFalse);
        expect(update.releasesPage, _releases);
      });
    }

    test('asks GitHub with a generic User-Agent and nothing else', () async {
      final github = _Github(releases: newer);
      await _checker(github.client).check();
      expect(github.requests, hasLength(2));
      for (final r in github.requests) {
        expect(r.headers['User-Agent'], 'AzeRPG');
        expect(r.headers.containsKey('Authorization'), isFalse);
        expect(r.body, isEmpty);
      }
      expect(
        github.requests.last.url.path,
        endsWith('/compare/aaaaaaa...ccccccc'),
      );
    });

    test('falls back to the release page when no file matches', () async {
      final github = _Github(
        releases: [
          _release('main-pre.3', 'ccccccc', files: ['notes.txt']),
        ],
      );
      final update = await _checker(github.client).check() as UpdateAvailable;
      expect(update.downloadUrl, '$_releases/tag/main-pre.3');
    });

    test('never links the .aab on Android', () async {
      final github = _Github(
        releases: [
          _release(
            'main-pre.3',
            'ccccccc',
            files: ['azerpg-android-ccccccc.aab'],
          ),
        ],
      );
      final update = await _checker(github.client).check() as UpdateAvailable;
      expect(update.downloadUrl, '$_releases/tag/main-pre.3');
    });

    test('takes the Windows zip when there is no installer', () async {
      final github = _Github(
        releases: [
          _release(
            'main-pre.3',
            'ccccccc',
            files: ['azerpg-windows-ccccccc.zip'],
          ),
        ],
      );
      final update =
          await _checker(
                github.client,
                platform: UpdatePlatform.windows,
              ).check()
              as UpdateAvailable;
      expect(
        update.downloadUrl,
        '$_releases/download/main-pre.3/azerpg-windows-ccccccc.zip',
      );
    });

    test('flags a test build from another branch as diverged', () async {
      final github = _Github(releases: newer, compare: 'diverged');
      final update = await _checker(github.client).check() as UpdateAvailable;
      expect(update.diverged, isTrue);
    });
  });

  group('the APK for the device', () {
    // In the order GitHub lists them: by name.
    const before = [
      'azerpg-android-ccccccc-armeabi-v7a.apk',
      'azerpg-android-ccccccc-x86_64.apk',
      'azerpg-android-ccccccc.aab',
      'azerpg-android-ccccccc.apk',
    ];
    const now = [
      'azerpg-android-ccccccc.aab',
      'azerpg-android-ccccccc.apk',
      'azerpg-android-ccccccc.armeabi-v7a.apk',
      'azerpg-android-ccccccc.x86_64.apk',
    ];

    Future<UpdateAvailable> check(List<String> files, List<String> abis) async {
      final github = _Github(
        releases: [_release('main-pre.3', 'ccccccc', files: files)],
      );
      return await _checker(github.client, abis: abis).check()
          as UpdateAvailable;
    }

    const download = '$_releases/download/main-pre.3';
    const page = '$_releases/tag/main-pre.3';

    for (final (files, abis, abi, file) in [
      (before, ['arm64-v8a', 'armeabi-v7a'], 'arm64-v8a', before[3]),
      (before, ['armeabi-v7a', 'armeabi'], 'armeabi-v7a', before[0]),
      (before, ['x86_64', 'arm64-v8a'], 'x86_64', before[1]),
      (now, ['arm64-v8a', 'armeabi-v7a'], 'arm64-v8a', now[1]),
      (now, ['armeabi-v7a'], 'armeabi-v7a', now[2]),
      (now, ['x86_64'], 'x86_64', now[3]),
    ]) {
      test('links $file to $abi', () async {
        final update = await check(files, abis);
        expect(update.downloadUrl, '$download/$file');
        expect(update.abi, abi);
      });
    }

    for (final abis in [
      <String>[],
      ['riscv64'],
    ]) {
      test('links the release page for the CPU types $abis', () async {
        final update = await check(now, abis);
        expect(update.downloadUrl, page);
        expect(update.abi, isNull);
      });
    }

    test('never offers another CPU type than the best one', () async {
      final update = await check([now[2]], ['arm64-v8a', 'armeabi-v7a']);
      expect(update.downloadUrl, page);
      expect(update.abi, isNull);
    });

    test('the new names list the arm64 APK first', () {
      final apks = now.where((n) => n.endsWith('.apk')).toList()..sort();
      expect(apks.first, 'azerpg-android-ccccccc.apk');
    });
  });

  group('up to date', () {
    test('when the build is the newest release, without comparing', () async {
      final github = _Github(
        releases: [
          _release('main-pre.3', 'ccccccc'),
          _release('main-pre.2', 'bbbbbbb', published: '2026-12-01T10:00:00Z'),
        ],
      );
      final result = await _checker(github.client, build: 'ccccccc').check();
      expect(result, isA<UpToDate>());
      expect((result as UpToDate).tag, 'main-pre.3');
      expect(result.releasesPage, _releases);
      expect(github.requests, hasLength(1));
    });

    test('when the build has a full-length commit id', () async {
      final github = _Github(releases: [_release('main-pre.3', 'ccccccc')]);
      final result = await _checker(
        github.client,
        build: 'ccccccc1234567890ccccccc1234567890abcdef',
      ).check();
      expect(result, isA<UpToDate>());
    });

    for (final status in ['identical', 'behind']) {
      test('when the build compares as $status', () async {
        final github = _Github(
          releases: [_release('main-pre.3', 'ccccccc')],
          compare: status,
        );
        expect(await _checker(github.client).check(), isA<UpToDate>());
      });
    }
  });

  group('which releases count', () {
    test('ignores other channels and drafts', () async {
      final github = _Github(
        releases: [
          _release('pilot-9', 'fffffff', published: '2026-12-15T10:00:00Z'),
          _release('pr-12-dev.1', 'eeeeeee', published: '2026-12-14T10:00:00Z'),
          _release(
            'main-pre.5',
            'ddddddd',
            published: '2026-12-13T10:00:00Z',
            draft: true,
          ),
          _release('main-pre.3', 'ccccccc', published: '2026-12-12T10:00:00Z'),
        ],
      );
      final update = await _checker(github.client).check() as UpdateAvailable;
      expect(update.tag, 'main-pre.3');
    });

    test('takes the newest by publish date, not list order', () async {
      final github = _Github(
        releases: [
          _release('main-pre.2', 'bbbbbbb', published: '2026-12-11T10:00:00Z'),
          _release('main-pre.3', 'ccccccc', published: '2026-12-12T10:00:00Z'),
        ],
      );
      final update = await _checker(github.client).check() as UpdateAvailable;
      expect(update.tag, 'main-pre.3');
    });

    test('follows the channel the build was made for', () async {
      final github = _Github(
        releases: [
          _release('pilot-9', 'fffffff'),
          _release('main-pre.3', 'ccccccc'),
        ],
      );
      final update =
          await _checker(github.client, channel: 'pilot').check()
              as UpdateAvailable;
      expect(update.tag, 'pilot-9');
    });

    test('fails clearly when the channel has no release', () async {
      final github = _Github(releases: [_release('pilot-9', 'fffffff')]);
      final result = await _checker(github.client).check();
      expect(result, isA<UpdateCheckFailed>());
      expect(result.releasesPage, _releases);
    });
  });

  group('failures come back as results', () {
    Future<void> expectFailed(UpdateChecker checker, Pattern message) async {
      final result = await checker.check();
      expect(result, isA<UpdateCheckFailed>());
      expect((result as UpdateCheckFailed).message, contains(message));
      expect(result.releasesPage, _releases);
    }

    test('offline', () async {
      await expectFailed(
        _checker(MockClient((_) async => throw http.ClientException('no'))),
        'Could not reach GitHub',
      );
    });

    test('a timeout', () async {
      final checker = UpdateChecker(
        client: MockClient((_) => Completer<http.Response>().future),
        build: 'aaaaaaa',
        channel: 'main-pre',
        platform: UpdatePlatform.android,
        timeout: const Duration(milliseconds: 20),
      );
      await expectFailed(checker, 'did not answer in time');
    });

    for (final code in [403, 429]) {
      test('a rate limit ($code)', () async {
        await expectFailed(
          _checker(MockClient((_) async => http.Response('', code))),
          'limiting requests',
        );
      });
    }

    test('a server error', () async {
      await expectFailed(
        _checker(MockClient((_) async => http.Response('', 500))),
        'could not read',
      );
    });

    test('malformed JSON', () async {
      await expectFailed(
        _checker(MockClient((_) async => http.Response('{nope', 200))),
        'could not read',
      );
    });

    test('JSON of the wrong shape', () async {
      await expectFailed(
        _checker(MockClient((_) async => http.Response('{"a":1}', 200))),
        'could not read',
      );
    });

    test('an unknown comparison status', () async {
      final github = _Github(
        releases: [_release('main-pre.3', 'ccccccc')],
        compare: 'weird',
      );
      await expectFailed(_checker(github.client), 'could not read');
    });

    test('a failed comparison', () async {
      final client = MockClient(
        (request) async => request.url.path.contains('/compare/')
            ? http.Response('', 404)
            : http.Response(
                jsonEncode([_release('main-pre.3', 'ccccccc')]),
                200,
              ),
      );
      await expectFailed(_checker(client), 'could not read');
    });
  });

  group('no check', () {
    for (final (label, build, channel) in [
      ('a development build', '', 'main-pre'),
      ('a build with no channel', 'aaaaaaa', ''),
    ]) {
      test('$label makes no request but keeps the releases link', () async {
        final github = _Github(releases: [_release('main-pre.3', 'ccccccc')]);
        final result = await _checker(
          github.client,
          build: build,
          channel: channel,
        ).check();
        expect(result, isA<UpdateCheckOff>());
        expect(result.releasesPage, _releases);
        expect(github.requests, isEmpty);
      });
    }
  });
}
