// The Google Play build's check of portraits (#1372): what is refused is not
// kept, on every way in, and a check that fails refuses.
import 'dart:ui' as ui;

import 'package:azerpg_client/screens/widgets/backup_restore.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portraits/portrait_check.dart';
import 'package:azerpg_client/services/portraits/portrait_image.dart';
import 'package:azerpg_client/services/portraits/portrait_ref.dart';
import 'package:azerpg_client/services/portraits/portrait_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/portraits.dart';

const _allowed = PortraitVerdict.allowed;
const _refused = PortraitVerdict.refused;
const _unchecked = PortraitVerdict.unchecked;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('exposure is refused from 40%, underwear from 50%', () {
    PortraitVerdict verdict(double exposed, double underwear) =>
        ModelPortraitCheck.verdictOf((exposed: exposed, underwear: underwear));
    expect(verdict(0, 0), _allowed);
    expect(verdict(0.39, 0.49), _allowed);
    expect(verdict(0.4, 0), _refused);
    expect(verdict(0, 0.5), _refused);
    expect(verdict(1, 1), _refused);
  });

  test('a picture without a score is unchecked', () {
    expect(ModelPortraitCheck.verdictOf(null), _unchecked);
    expect(
      ModelPortraitCheck.verdictOf((exposed: double.nan, underwear: 0)),
      _unchecked,
    );
    expect(
      ModelPortraitCheck.verdictOf((exposed: 0, underwear: double.nan)),
      _unchecked,
    );
  });

  test('a build without the model leaves every picture unchecked', () async {
    final jpeg = await portraitJpeg();
    expect(await const ModelPortraitCheck().check([jpeg, jpeg]), [
      _unchecked,
      _unchecked,
    ]);
    final broken = ModelPortraitCheck(
      loadModel: () async => throw StateError('gone'),
    );
    expect(await broken.check([jpeg]), [_unchecked]);
    expect(await broken.check([]), isEmpty);
  });

  group('the model reads', () {
    const side = 448;
    const plane = side * side;
    // White, in the red numbers.
    final white = closeTo((1 - 0.48145466) / 0.26862954, 1e-5);

    test('red, green and blue apart, in the middle of a white square', () {
      final image = img.Image(width: 512, height: 768);
      img.fill(image, color: img.ColorRgb8(255, 0, 51));
      final pixels = portraitPixels(image);
      expect(pixels, hasLength(3 * plane));
      const middle = side ~/ 2 * side + side ~/ 2;
      expect(pixels[middle], white);
      expect(
        pixels[plane + middle],
        closeTo((0 - 0.4578275) / 0.26130258, 1e-5),
      );
      expect(
        pixels[2 * plane + middle],
        closeTo((0.2 - 0.40821073) / 0.27577711, 1e-5),
      );
      // The picture is 299 of the 448 wide, so its sides are white.
      const left = side ~/ 2 * side + 10;
      const right = side ~/ 2 * side + side - 10;
      for (final at in [left, right]) {
        expect(pixels[plane + at], closeTo((1 - 0.4578275) / 0.26130258, 1e-5));
      }
    });

    test('a small picture enlarged', () {
      final image = img.Image(width: 1, height: 3);
      final pixels = portraitPixels(image);
      expect(pixels.first, white);
      expect(
        pixels[side ~/ 2 * side + side ~/ 2],
        closeTo((0 - 0.48145466) / 0.26862954, 1e-5),
      );
    });
  });

  group('the store', () {
    test('keeps what is allowed, and asks once', () async {
      final check = FakePortraitCheck(_allowed);
      final (store, _) = tempPortraits(check: check);
      final jpeg = await portraitJpeg();
      await store.ensureAllowed(jpeg);
      final id = await store.save(jpeg);
      expect(await store.read(id), jpeg);
      expect(await store.saveAll([jpeg]), 0);
      expect(check.calls, hasLength(1));
    });

    test('checks a picture whose file is from before the check', () async {
      final (before, dir) = tempPortraits();
      final jpeg = await portraitJpeg();
      await before.save(jpeg);
      final store = PortraitStore(
        rootFor: () async => dir.path,
        check: FakePortraitCheck(_refused),
      );
      await expectLater(
        store.ensureAllowed(jpeg),
        throwsA(isA<PortraitException>()),
      );
      expect(await store.saveAll([jpeg]), 1);
    });

    for (final verdict in [_refused, _unchecked]) {
      test('does not keep what is ${verdict.name}, and says why', () async {
        final (store, dir) = tempPortraits(check: FakePortraitCheck(verdict));
        final jpeg = await portraitJpeg();
        for (final attempt in [store.ensureAllowed, store.save]) {
          await expectLater(
            attempt(jpeg),
            throwsA(
              isA<PortraitException>().having(
                (error) => error.message,
                'message',
                contains(verdict == _refused ? 'sexual' : 'not be checked'),
              ),
            ),
          );
        }
        expect(await store.saveAll([jpeg]), 1);
        expect(dir.listSync(), isEmpty);
      });
    }
  });

  test('an import keeps its campaign without the refused portraits', () async {
    final good = await portraitJpeg();
    final bad = await portraitJpeg(const ui.Color(0xFF884422));
    final phone = MemoryDatabase();
    final (sent, _) = tempPortraits();
    await saveCampaignRows(phone, 'c');
    for (final (name, picture) in [('bram', good), ('cora', bad)]) {
      await phone.put('characters', name, {
        ...withPortrait({'id': name, 'name': name}, await sent.save(picture)),
        'role': 'npc',
        'description': 'A fisher.',
      });
    }
    final file = await CampaignPorter(phone, portraits: sent).backupFile();

    final check = FakePortraitCheck(
      _allowed,
      verdictOf: (jpeg) => PortraitStore.idOf(jpeg) == PortraitStore.idOf(bad)
          ? _refused
          : _allowed,
    );
    final (kept, _) = tempPortraits(check: check);
    final tablet = MemoryDatabase();
    final porter = CampaignPorter(tablet, portraits: kept);
    final result = await porter.apply(
      await porter.plan(CampaignBundle.decode(file.bytes)),
    );

    expect(check.calls.single, hasLength(2), reason: 'checked together');
    expect(await tablet.get('campaigns', 'c'), isNotNull);
    expect(await tablet.get('characters', 'cora'), isNotNull);
    expect(await kept.read(PortraitStore.idOf(good)), good);
    expect(await kept.read(PortraitStore.idOf(bad)), isNull);
    expect(result.portraitsRefused, 1);
    expect(restoredMessage(result), contains('1 portrait was left out'));
  });

  test('an import says how many portraits were left out', () {
    ImportResult result(int refused) => ImportResult(
      titles: const [],
      settingsImported: false,
      portraitsRefused: refused,
    );
    expect(result(0).portraitsRefusedMessage, isNull);
    expect(result(3).portraitsRefusedMessage, startsWith('3 portraits were'));
  });
}
