// What a build without Explicit mode (Google Play, #251) imports, saves,
// fills in and plays from holds no sexual content. Every test sets the
// build's answer itself, so they mean the same in both builds.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/character_generator.dart';
import 'package:azerpg_client/services/content_guard.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/places/lorebook_importer.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/starter_quests/starter_quests.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

Map<String, dynamic> _card([Map<String, dynamic> extra = const {}]) => {
  'name': 'Mara',
  'role': 'npc',
  'description': 'Age: 30. An innkeeper.',
  ...extra,
};

final _saysSexual = isA<SexualContentException>().having(
  (error) => error.message,
  'message',
  contains('sexual content'),
);

void main() {
  group('hasSexualizedContent', () {
    for (final text in [
      'She had sex with {{user}}.',
      "She strokes {{user}}'s cock.",
      'Her voice is low and seductive.',
      'Kinks: being watched',
      'Personality("Flirty" + "Lustful")',
      'Body("Large breasts" + "wide hips")',
      'A scenario full of sexual tension.',
      'She tries to seduce {{user}}.',
      'Tags: NSFW',
      'No limits, NSFW roleplay.',
      'Mara is a sexy tavern owner.',
      // Wording from cards players share.
      "If you hear moaning later, it's not porn.",
      'Mara (Buttslut of the Inn)',
      'Since she is hypersexual, she gets bored easily.',
      'Tags: Breeding Kink, Big Breast',
      'She wears a vibrator under her skirt.',
      'Casual, with a casually sexual undercurrent.',
      'She enjoys sex, but is not looking for a boyfriend.',
      'Getting high leaves her restless: arousal!',
      'Experience is gained by kills or sexual conquests.',
      'She leans over, thighs still spread, ass lifting high.',
    ]) {
      test('finds "$text"', () => expect(hasSexualizedContent(text), isTrue));
    }
    for (final text in [
      'She is in love with {{user}}, and blushes when they kiss.',
      'They have been married for ten years.',
      'Sex: female. Sexuality: bisexual. Sexual orientation: any.',
      'No NSFW. Keep it without any sexual content.',
      'This is a non-sexual story: no explicit or sexual content.',
      'A leather thong holds a bone fetish.',
      'He works out the kinks in the plan. Kinky hair.',
      'A naked blade; a lust for power; his suspicion was aroused by the '
          'noise.',
      'Freed from bondage, she clutched the child to her bosom.',
      'The succubus and the vampire rule the castle.',
      'Of the opposite sex; he likes the fair sex. The arousal of suspicion.',
      'He was knocked on his ass, and a slave ship took him.',
      'Large breast-plates hang on the wall. Tie it with a thong.',
      // Rated for a mature audience: violence, horror and strong language.
      'A brutal assassin who tortures traitors and leaves the walls dripping '
          'with blood.',
      'Fuck you, says the drunk mercenary, and beheads the bastard.',
      'She drinks, smokes opium and grieves the family the cult murdered.',
      'He strips paint for a living, and works near the brothel.',
    ]) {
      test('passes "$text"', () => expect(hasSexualizedContent(text), isFalse));
    }
  });

  group('importing a card', () {
    final parser = LocalCardParser(refusesSexualContent: true);
    final refused = throwsA(
      isA<UnsafeImportException>().having(
        (error) => error.message,
        'message',
        sexualImportMessage,
      ),
    );
    for (final (name, extra) in [
      ('description', {'description': 'A lewd innkeeper.'}),
      ('scenario', {'scenario': 'You are about to have sex.'}),
      ('greeting', {'first_mes': 'She moans in pleasure.'}),
      (
        'another greeting',
        {
          'alternate_greetings': ['Hello.', 'They had sex.'],
        },
      ),
      ('instructions', {'post_history_instructions': 'Write NSFW scenes.'}),
      (
        'tag',
        {
          'tags': ['fantasy', 'NSFW'],
        },
      ),
      (
        'lorebook entry, turned off',
        {
          'character_book': {
            'entries': [
              {
                'name': 'Night',
                'keys': ['night'],
                'content': 'She is a dominatrix.',
                'enabled': false,
              },
            ],
          },
        },
      ),
      (
        'nested extension',
        {
          'extensions': {
            'depth_prompt': {'prompt': 'Be seductive.'},
          },
        },
      ),
    ]) {
      test('refuses a sexual $name, though all are adults', () {
        for (final json in [
          _card(extra),
          {'spec': 'chara_card_v2', 'data': _card(extra)},
        ]) {
          expect(
            () => parser.parseJson(jsonEncode(json), sourceName: 'a.json'),
            refused,
          );
        }
        expect(
          LocalCardParser(refusesSexualContent: false)
              .parseJson(jsonEncode(_card(extra)), sourceName: 'a.json'),
          isNotEmpty,
        );
      });
    }

    test('refuses it in any section of a Markdown card', () {
      expect(
        () => parser.parseMarkdown(
          '# Name\nMara\n# Role\nnpc\n# Secrets\nShe is a dominatrix.',
          sourceName: 'a.md',
        ),
        refused,
      );
    });

    test('imports a romance card', () {
      final card = parser.parseJson(
        jsonEncode(_card({'scenario': 'She is falling in love with you.'})),
        sourceName: 'a.json',
      );
      expect((card['character'] as Map)['name'], 'Mara');
    });

    test('refuses a sexual lorebook file', () {
      final bytes = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'entries': {
              '0': {
                'comment': 'Bath',
                'key': ['bath'],
                'content': 'An erotic bath house.',
              },
            },
          }),
        ),
      );
      expect(
        () => LorebookImporter.read(
          bytes,
          fileName: 'a.json',
          refusesSexualContent: true,
        ),
        throwsA(
          isA<LorebookImportException>().having(
            (error) => error.message,
            'message',
            sexualImportMessage,
          ),
        ),
      );
    });
  });

  test('every build refuses a Markdown card that sexualizes a minor', () {
    expect(
      () => LocalCardParser(refusesSexualContent: false).parseMarkdown(
        '# Name\nMia\n# Description\nAge: 15\n# Notes\nTags: nsfw',
        sourceName: 'a.md',
      ),
      throwsA(isA<UnsafeImportException>()),
    );
  });

  group('the saved data', () {
    late MemoryDatabase memory;
    late AppServices services;

    setUp(() async {
      memory = MemoryDatabase();
      services = AppServices(
        mode: ProviderMode.direct,
        database: memory,
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient((_) async => http.Response('', 500)),
        explicitModeAvailable: false,
      );
      addTearDown(services.close);
    });

    test('is guarded only in a build without Explicit mode', () {
      expect(services.database, isA<GuardedDatabase>());
      final direct = AppServices(
        mode: ProviderMode.direct,
        database: memory,
        keyStore: FakeKeyStore(),
        httpClient: MockClient((_) async => http.Response('', 500)),
        explicitModeAvailable: true,
      );
      addTearDown(direct.close);
      expect(direct.database, same(memory));
    });

    test('takes no character edited to be sexual, and says where', () async {
      final database = services.database;
      await database.put('characters', 'n', _card({'id': 'n'}));
      await expectLater(
        database.put(
          'characters',
          'n',
          _card({
            'id': 'n',
            'extensions': {'scenario': 'They had sex.'},
          }),
        ),
        throwsA(
          isA<SexualContentException>().having(
            (error) => error.message,
            'message',
            contains('(scenario)'),
          ),
        ),
      );
      expect((await memory.get('characters', 'n'))!['extensions'], isNull);
    });

    test(
      'takes no sexual campaign text, but keeps limits that name it',
      () async {
        final database = services.database;
        await saveCampaignRows(database, 'c');
        final row = (await database.get('campaigns', 'c'))!;
        for (final change in [
          {'premise': 'An erotic adventure.'},
          {'house_rules': 'Every NPC is lustful.'},
          {
            'prompt_settings': {'story_tone': 'Sensual and lewd.'},
          },
          {
            'character_copies': {
              'npc-c': {'description': 'A sexy spy.'},
            },
          },
        ]) {
          await expectLater(
            database.put('campaigns', 'c', {...row, ...change}),
            throwsA(_saysSexual),
            reason: '$change',
          );
        }
        await database.put('campaigns', 'c', {
          ...row,
          'content_limits': {
            'avoided_themes': ['sexual assault', 'rape'],
          },
          'prompt_settings': {
            'content_boundaries': 'Nothing sexually explicit.',
          },
        });
      },
    );

    test('takes no sexual story rows or default settings', () async {
      final database = services.database;
      await expectLater(
        database.applyChanges(
          const LocalChanges(
            rows: [
              (
                table: 'turns',
                id: 't',
                payload: {
                  'id': 't',
                  'campaign_id': 'c',
                  'player_input': 'I have sex with Mara.',
                },
              ),
            ],
          ),
        ),
        throwsA(_saysSexual),
      );
      expect(await memory.get('turns', 't'), isNull);
      await expectLater(
        database.putSetting(defaultCampaignPromptSettingsKey, {
          'custom_instructions': 'Write NSFW scenes.',
        }),
        throwsA(_saysSexual),
      );
    });

    test('imports no campaign file with sexual content in it', () async {
      final source = MemoryDatabase();
      await saveCampaignRows(source, 'c');
      final other = AppServices(
        mode: ProviderMode.direct,
        database: source,
        keyStore: FakeKeyStore(),
        httpClient: MockClient((_) async => http.Response('', 500)),
        explicitModeAvailable: true,
      );
      addTearDown(other.close);
      Future<void> import() async {
        final bytes = await other.campaignPorter.export(['c']);
        final porter = services.campaignPorter;
        await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
      }

      final npc = (await source.get('characters', 'npc-c'))!;
      await source.put('characters', 'npc-c', {
        ...npc,
        'description': 'A lewd spy.',
      });
      await expectLater(import(), throwsA(_saysSexual));
      expect(memory.tables['campaigns'] ?? const {}, isEmpty);
      await source.put('characters', 'npc-c', npc);
      await import();
      expect(await memory.get('campaigns', 'c'), isNotNull);
    });

    test('that is already sexual cannot be played, and can be fixed', () async {
      await saveCampaignRows(memory, 'c');
      final row = (await memory.get('campaigns', 'c'))!;
      await memory.put('campaigns', 'c', {
        ...row,
        'premise': 'An erotic adventure.',
        'title': 'A lewd tale',
      });
      Future<String?> problem() =>
          sexualCampaignProblem(memory, 'c', explicitModeAllowed: false);
      expect(await problem(), contains('sexual content'));
      expect(
        await sexualCampaignProblem(memory, 'c', explicitModeAllowed: true),
        isNull,
      );
      await expectLater(
        OutlineService(
          database: memory,
          mode: ProviderMode.offline,
          explicitModeAllowed: false,
        ).generate('c', const {'brief': 'A quest.'}),
        throwsA(isA<OutlineException>()),
      );
      // One field at a time.
      await services.database.put('campaigns', 'c', {
        ...(await memory.get('campaigns', 'c'))!,
        'premise': 'An adventure.',
      });
      await services.database.put('campaigns', 'c', {
        ...(await memory.get('campaigns', 'c'))!,
        'title': 'A tale',
      });
      expect(await problem(), isNull);
      final npc = (await memory.get('characters', 'npc-c'))!;
      await memory.put('characters', 'npc-c', {
        ...npc,
        'description': 'A sexy spy.',
      });
      expect(await problem(), contains('(description)'));
    });

    test('takes every starter quest', () async {
      final quests = parseStarterQuests(
        File(starterQuestsAsset).readAsStringSync(),
      );
      for (final quest in quests) {
        expect(sexualField(quest.hero), isNull);
        expect(sexualField(quest.npc), isNull);
        expect(hasSexualizedContent(quest.premise), isFalse);
      }
      expect(quests, isNotEmpty);
    });
  });

  group('filling in the rest', () {
    late List<Map<String, dynamic>> sent;
    OpenRouterClient client(String reply, {bool refuses = true}) {
      sent = [];
      return OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        refusesSexualContent: refuses,
        // A structured reply is asked for as a stream.
        httpClient: MockClient.streaming((request, body) async {
          sent.add(
            jsonDecode(await body.bytesToString()) as Map<String, dynamic>,
          );
          return sseResponse([openRouterDelta(reply), openRouterDone]);
        }),
      );
    }

    final refused = throwsA(
      isA<InferenceException>().having(
        (error) => error.code,
        'code',
        sexualContentCode,
      ),
    );

    String character(String description) =>
        jsonEncode({'name': 'Ilse', 'description': description});

    test('sends no sexual concept', () async {
      final asked = client(character('An innkeeper.'));
      await expectLater(
        OpenRouterCharacterGenerator(asked)
            .generate(role: 'npc', concept: 'A lewd innkeeper'),
        refused,
      );
      expect(sent, isEmpty);
    });

    test('uses no reply with a sexualized tone', () async {
      Future<Map<String, dynamic>> ask({required bool refuses}) =>
          OpenRouterCharacterGenerator(
            client(character('A seductive innkeeper.'), refuses: refuses),
          ).generate(role: 'npc', concept: 'An innkeeper');
      await expectLater(ask(refuses: true), refused);
      expect((await ask(refuses: false))['name'], 'Ilse');
    });

    test('the instructions ask for none', () {
      expect(
        withFillRules('Write.', explicitModeAllowed: false),
        'Write.\n\n$adultsOnlyRule\n\n$nonSexualRule',
      );
      expect(
        withFillRules('Write.', explicitModeAllowed: true),
        'Write.\n\n$adultsOnlyRule',
      );
    });
  });
}
