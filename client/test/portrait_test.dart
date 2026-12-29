// Character portraits (#1365): preparing an untrusted picture, keeping it,
// cleaning up, and the PNG card and bundle round trips.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/characters/character_card_png.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portable/safety_copies.dart';
import 'package:azerpg_client/services/portraits/portrait_cleaner.dart';
import 'package:azerpg_client/services/portraits/portrait_image.dart';
import 'package:azerpg_client/services/portraits/portrait_ref.dart';
import 'package:azerpg_client/services/portraits/portrait_store.dart';
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/png_fixtures.dart';
import 'support/portraits.dart';

Future<(int, int)> _size(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  return (image.width, image.height);
}

/// A PNG that only claims to be [width] by [height].
Uint8List _claims(int width, int height) {
  final size = ByteData(8)
    ..setUint32(0, width)
    ..setUint32(4, height);
  return (PngBuilder()
        ..chunk('IHDR', [...size.buffer.asUint8List(), 8, 2, 0, 0, 0])
        ..chunk('IDAT', [0x78, 0x9C, 3, 0, 0, 0, 0, 1]))
      .build();
}

Future<void> _give(MemoryDatabase db, String id, String? portrait) async =>
    db.put(
      'characters',
      id,
      withPortrait((await db.get('characters', id))!, portrait),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('preparing a picture', () {
    test('scales it down into the box and keeps its shape', () async {
      final jpeg = await preparePortrait(
        await picturePng(width: 2000, height: 1000),
      );

      expect(isStoredPortrait(jpeg!), isTrue);
      expect(await _size(jpeg), (512, 256));
    });

    test('does not enlarge a small one', () async {
      final jpeg = await preparePortrait(
        await picturePng(width: 40, height: 60),
      );
      expect(await _size(jpeg!), (40, 60));
    });

    test('a flat picture is no portrait', () async {
      expect(await preparePortrait(await picturePng(flat: true)), isNull);
      expect(await preparePortrait(cardPng(const {'name': 'Mara'})), isNull);
    });

    test('refuses what is not a usable picture', () async {
      final whole = await picturePng();
      for (final (name, bytes) in [
        ('text', utf8.encode('not a picture')),
        ('empty', Uint8List(0)),
        ('damaged', Uint8List.sublistView(whole, 0, 40)),
        ('too many pixels', _claims(16000, 16000)),
        ('too long a side', _claims(100000, 1)),
        ('too large a file', Uint8List(PortraitLimits.maxFileBytes + 1)),
      ]) {
        await expectLater(
          preparePortrait(bytes),
          throwsA(isA<PortraitException>()),
          reason: name,
        );
      }
    });

    test(
      'a header with a size over the limit is not a kept portrait',
      () async {
        final jpeg = Uint8List.fromList(await portraitJpeg());
        var at = 2;
        while (jpeg[at + 1] != 0xC0) {
          at += 2 + (jpeg[at + 2] << 8 | jpeg[at + 3]);
        }
        jpeg[at + 7] = 0x40; // 16384 or more wide
        expect(isStoredPortrait(jpeg), isFalse);
        expect(isStoredPortrait(Uint8List.sublistView(jpeg, 0, 20)), isFalse);
        expect(isStoredPortrait(await picturePng()), isFalse);
      },
    );
  });

  group('the store', () {
    test('reads what it kept, also after a restart', () async {
      final (store, dir) = tempPortraits();
      final jpeg = await portraitJpeg();

      final id = await store.save(jpeg);
      expect(await store.save(jpeg), id);

      final next = PortraitStore(rootFor: () async => dir.path);
      expect(await next.read(id), jpeg);
      expect(dir.listSync(), hasLength(1));
    });

    test('a missing, damaged or badly named one is null', () async {
      final (store, dir) = tempPortraits();
      final id = await store.save(await portraitJpeg());

      expect(await store.read('0' * 64), isNull);
      expect(await store.read('../secret'), isNull);
      File('${dir.path}/$id.jpg').writeAsBytesSync([1, 2, 3]);
      expect(await store.read(id), isNull);
    });

    test('keeps only prepared pictures', () async {
      final (store, _) = tempPortraits();
      await expectLater(
        store.save(await picturePng()),
        throwsA(isA<PortraitException>()),
      );
    });
  });

  group('deleting', () {
    late MemoryDatabase db;
    late PortraitStore store;
    late CharacterLibraryService library;
    late String id;

    setUp(() async {
      db = MemoryDatabase();
      (store, _) = tempPortraits();
      library = CharacterLibraryService(
        db,
        portraits: PortraitCleaner(db, store),
      );
      id = await store.save(await portraitJpeg());
      for (final name in ['bram', 'cora']) {
        await db.put('characters', name, {
          'id': name,
          'name': name,
          'role': 'npc',
          'description': 'A fisher.',
        });
      }
      await _give(db, 'bram', id);
    });

    test('a character removes its picture', () async {
      await library.delete('bram');
      expect(await store.read(id), isNull);
    });

    test('keeps a picture another character has', () async {
      await _give(db, 'cora', id);
      await library.delete('bram');
      expect(await store.read(id), isNotNull);
      await library.delete('cora');
      expect(await store.read(id), isNull);
    });

    test('keeps a picture a campaign copy has', () async {
      await saveCampaignRows(
        db,
        'c',
        campaign: {
          characterCopiesKey: {
            'npc-c': withPortrait({'id': 'npc-c', 'name': 'Edrin'}, id),
          },
        },
      );
      await library.delete('bram');
      expect(await store.read(id), isNotNull);
    });

    test('keeps a picture a safety copy brings back', () async {
      await saveCampaignRows(db, 'c');
      await _give(db, 'npc-c', id);
      await library.delete('bram');
      final copies = SafetyCopies(db);
      await CampaignDeleter(db, safetyCopies: copies).delete('c');
      await library.delete('npc-c');

      final copy = (await copies.list()).single;
      expect(copy.portraits, [id]);
      await PortraitCleaner(db, store).removeUnused();
      expect(await store.read(id), isNotNull);

      await copies.bringBack(copy.id);
      expect(portraitIdOf(await db.get('characters', 'npc-c')), id);
    });

    test('the startup clean-up removes only unused pictures', () async {
      final other = await store.save(
        await portraitJpeg(const ui.Color(0xFF884422)),
      );
      await PortraitCleaner(db, store).removeUnused();
      expect(await store.read(other), isNull);
      expect(await store.read(id), isNotNull);
    });
  });

  group('a card file', () {
    test('a PNG card has the portrait and the same card data', () async {
      final picture = await portraitPng(await portraitJpeg());
      final row = {
        'id': 'mara',
        'name': 'Mara',
        'role': 'npc',
        'description': 'A cartographer. Žofie.',
        'personality': ['Curious'],
        'extensions': {'first_mes': 'Mara looks up.', portraitKey: 'a' * 64},
      };
      final card = CharacterLibraryService.cardJson(row);
      expect(jsonEncode(card), isNot(contains('a' * 64)));

      final file = cardPng(card, picture: picture);

      expect(await _size(file), (300, 400));
      expect(await preparePortrait(file), isNotNull);
      Map<String, dynamic> read(Uint8List png) =>
          (LocalCardParser().parsePng(png, sourceName: 'mara.png')['character']
                as Map<String, dynamic>)
            ..remove('provenance');
      final (was, now) = (read(cardPng(card)), read(file));
      expect(now..remove('id'), was..remove('id'));
      expect(now['name'], 'Mara');
    });

    test('cannot name one of this device\'s pictures', () {
      final parsed = LocalCardParser().parseJson(
        jsonEncode(charaCardV2(data: {portraitKey: 'a' * 64})),
        sourceName: 'mara.json',
      );
      expect(jsonEncode(parsed), isNot(contains(portraitKey)));
    });
  });

  test('the outline prompt does not name the portrait', () {
    final card = outlineCardJson({
      'name': 'Mara',
      'role': 'npc',
      'description': 'A cartographer.',
      'extensions': {'scenario': 'A map room.', portraitKey: 'a' * 64},
    });
    expect(jsonEncode(card), contains('A map room.'));
    expect(jsonEncode(card), isNot(contains('a' * 64)));
  });

  group('a bundle', () {
    late MemoryDatabase phone;
    late PortraitStore store;
    late String id;

    setUp(() async {
      phone = MemoryDatabase();
      (store, _) = tempPortraits();
      id = await store.save(await portraitJpeg());
      await saveCampaignRows(phone, 'c');
    });

    Future<(MemoryDatabase, PortraitStore)> restore(Uint8List file) async {
      final laptop = MemoryDatabase();
      final (pictures, _) = tempPortraits();
      final porter = CampaignPorter(laptop, portraits: pictures);
      await porter.apply(await porter.plan(CampaignBundle.decode(file)));
      return (laptop, pictures);
    }

    test('without portraits keeps its older version', () async {
      final file = await CampaignPorter(phone, portraits: store).backupFile();
      final json = jsonDecode(utf8.decode(file.bytes)) as Map<String, dynamic>;
      expect(
        json['format_version'],
        lessThan(CampaignBundle.portraitsFormatVersion),
      );
      expect((json['content'] as Map).containsKey('portraits'), isFalse);
      final (laptop, _) = await restore(file.bytes);
      expect(await laptop.get('campaigns', 'c'), isNotNull);
    });

    test('an export and a backup bring the portraits', () async {
      await _give(phone, 'npc-c', id);
      final porter = CampaignPorter(phone, portraits: store);
      for (final file in [
        await porter.exportFile(['c']),
        await porter.backupFile(),
      ]) {
        final json =
            jsonDecode(utf8.decode(file.bytes)) as Map<String, dynamic>;
        expect(json['format_version'], CampaignBundle.portraitsFormatVersion);
        final (laptop, pictures) = await restore(file.bytes);
        final npc = (await laptop.list('characters'))
            .singleWhere((row) => row['name'] == 'Edrin');
        expect(portraitIdOf(npc), id);
        expect(await pictures.read(id), await store.read(id));
      }
    });

    test('a portrait whose file is gone does not stop the export', () async {
      await _give(phone, 'npc-c', 'a' * 64);
      final file = await CampaignPorter(
        phone,
        portraits: store,
      ).exportFile(['c']);
      final (laptop, pictures) = await restore(file.bytes);
      expect(await laptop.get('campaigns', 'c'), isNotNull);
      expect(await pictures.isEmpty, isTrue);
    });

    test('too large with portraits, it goes without them', () async {
      final plain = await CampaignPorter(
        phone,
        portraits: store,
      ).exportFile(['c']);
      await _give(phone, 'npc-c', id);
      final export = await CampaignPorter(
        phone,
        portraits: store,
        maxBytes: plain.bytes.length + 200,
      ).exportFile(['c']);
      expect(export.portraitsLeftOut, isTrue);
      final (laptop, pictures) = await restore(export.bytes);
      expect(await laptop.get('campaigns', 'c'), isNotNull);
      expect(await pictures.isEmpty, isTrue);
    });

    test('bad portraits are dropped and the campaign imported', () async {
      await _give(phone, 'npc-c', id);
      final jpeg = (await store.read(id))!;
      final export = await CampaignPorter(
        phone,
        portraits: store,
      ).exportFile(['c']);
      final content = CampaignBundle.decode(export.bytes).content;
      for (final bad in <Object?>[
        {id: 'not base64!'},
        {id: base64Encode(await picturePng())},
        {id: 7},
        {'../../evil': base64Encode(jpeg)},
        {'b' * 64: base64Encode(jpeg)},
        'text',
        null,
      ]) {
        final file = utf8.encode(
          jsonEncode({
            ...jsonDecode(utf8.decode(export.bytes)) as Map<String, dynamic>,
            'content': {...content, 'portraits': bad},
            'checksum': CampaignBundle.checksumOf({
              ...content,
              'portraits': bad,
            }),
          }),
        );
        final (laptop, pictures) = await restore(file);
        expect(await laptop.get('campaigns', 'c'), isNotNull);
        expect(await pictures.isEmpty, isTrue, reason: '$bad');
      }
    });
  });
}
