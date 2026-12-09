// The conversation and character-setup logic, tested without widgets (#155).
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_import_service.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/ids.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// A server that keeps played turns; [failNext] makes the next turn fail
/// after it was saved, as a dropped connection would.
class _Server extends TurnStreamClient {
  _Server() : super(baseUrl: 'http://test');

  final turns = <Map<String, dynamic>>[];
  final sentIds = <String?>[];
  bool failNext = false;
  bool offline = false;

  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async {
    if (offline) throw const TurnStreamException('offline');
    return List.of(turns);
  }

  @override
  Future<String> loadRecap(String campaignId) async => '${turns.length} turns';

  @override
  Stream<TurnEvent> streamTurnEvents(
      {required String campaignId,
      required String playerInput,
      String? turnId}) async* {
    sentIds.add(turnId);
    if (!turns.any((turn) => turn['id'] == turnId)) {
      turns.add({
        'id': turnId,
        'player_input': playerInput,
        'narration': 'Narration for $playerInput',
      });
    }
    yield TurnEvent.narration('Narration for $playerInput');
    if (failNext) {
      failNext = false;
      throw const TurnStreamException('Disconnected', requestId: 'r-1');
    }
  }
}

void main() {
  group('ConversationController', () {
    late _Server server;
    late LocalCacheStore store;
    var ids = 0;

    ConversationController controller() => ConversationController(
          campaignId: 'c',
          streamClient: server,
          cache: ConversationCache(store, 'c'),
          newTurnId: () => 'turn-${++ids}',
        );

    setUp(() {
      server = _Server();
      store = LocalCacheStore.forDevice(storage: MemoryStorage());
      ids = 0;
    });

    test('plays a turn and shows it from the server', () async {
      final conversation = controller();
      await conversation.reload();

      expect(conversation.send('  look  '), isTrue);
      await pumpEventQueue();

      expect(server.sentIds, ['turn-1']);
      expect(conversation.status, TurnStatus.completed);
      expect(conversation.messages.map((m) => m.text),
          ['look', 'Narration for look']);
      expect(conversation.recap, '1 turns');
      expect(conversation.canSend, isTrue);
    });

    test('a failed turn is retried with the same ID', () async {
      final conversation = controller();
      await conversation.reload();
      server.failNext = true;

      conversation.send('open the gate');
      await pumpEventQueue();
      expect(conversation.status, TurnStatus.failed);
      expect(conversation.errorMessage, 'Disconnected (Request r-1)');
      expect(conversation.canSend, isFalse);

      conversation.retry();
      await pumpEventQueue();

      expect(server.sentIds, ['turn-1', 'turn-1']);
      expect(server.turns, hasLength(1));
      expect(conversation.status, TurnStatus.completed);
    });

    test('a turn sent before a restart is offered for retry', () async {
      await ConversationCache(store, 'c')
          .savePending((turnId: 'turn-9', input: 'wait'));

      final conversation = controller();
      await conversation.reload();

      expect(conversation.status, TurnStatus.failed);
      expect(conversation.errorMessage,
          'A previous turn was interrupted. Retry to recover it.');
      conversation.retry();
      await pumpEventQueue();
      expect(server.sentIds, ['turn-9']);
    });

    test('offline, the cached history is shown', () async {
      final online = controller();
      await online.reload();
      online.send('look');
      await pumpEventQueue();
      server.offline = true;

      final offline = controller();
      await offline.reload();

      expect(offline.status, TurnStatus.offline);
      expect(
          offline.messages.map((m) => m.text), ['look', 'Narration for look']);
      expect(offline.canSend, isFalse);
      expect(offline.canRetry, isTrue);
    });

    test('nothing is sent while a turn is waiting to be retried', () async {
      final conversation = controller();
      await conversation.reload();
      server.failNext = true;
      conversation.send('look');
      await pumpEventQueue();

      expect(conversation.send('something else'), isFalse);
      expect(server.sentIds, ['turn-1']);
    });
  });

  test('newUuid makes version 4 UUIDs', () {
    expect(
        newUuid(),
        matches(RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
  });

  group('CharacterImportService', () {
    CharacterCard card(Map<String, dynamic> character,
            [List<Map<String, dynamic>> diagnostics = const []]) =>
        CharacterCard.fromJson(
            {'character': character, 'diagnostics': diagnostics});

    AttachCheck check(CharacterCard? card,
            {String name = 'Mara',
            String description = 'A cartographer.',
            bool roleConfirmed = false}) =>
        CharacterImportService.checkAttach(
            card: card,
            name: name,
            description: description,
            role: CharacterRole.user,
            roleConfirmed: roleConfirmed);

    String? blocked(AttachCheck result) =>
        result is AttachBlocked ? result.message : null;

    const mara = {
      'name': 'Mara',
      'description': 'A cartographer.',
      'role': 'user'
    };

    test('detects the format and encodes the content', () {
      expect(CharacterImportService.formatFor('PNG'), 'png');
      expect(CharacterImportService.formatFor('json'), 'json');
      expect(CharacterImportService.formatFor('md'), 'markdown');
      expect(CharacterImportService.formatFor(null), 'markdown');
      final bytes = Uint8List.fromList(utf8.encode('{"a":1}'));
      expect(CharacterImportService.encode(bytes, extension: 'json'),
          (format: 'json', content: '{"a":1}'));
      expect(CharacterImportService.encode(bytes, extension: 'png').content,
          base64Encode(bytes));
    });

    test('strips a Markdown code fence', () {
      expect(CharacterImportService.stripCodeFence('```json\n{"a":1}\n```'),
          '{"a":1}');
      expect(CharacterImportService.stripCodeFence(' {"a":1} '), '{"a":1}');
    });

    test('a typed-in character is attached with the slot role', () {
      final result = check(null);
      expect(result, isA<AttachReady>());
      expect((result as AttachReady).character,
          {'name': 'Mara', 'role': 'user', 'description': 'A cartographer.'});
    });

    test('blocks a missing name and unapplied edits', () {
      expect(blocked(check(null, name: ' ')), 'Enter a character name.');
      expect(blocked(check(null, name: 'Unnamed character')),
          'Enter a character name.');
      expect(blocked(check(card(mara), description: 'Changed')),
          'Apply the reviewed changes before attaching.');
    });

    test('an ambiguous role must be confirmed; a wrong role is refused', () {
      final ambiguous = card({
        ...mara,
        'role': 'npc'
      }, [
        {'code': 'ambiguous_role', 'severity': 'warning'}
      ]);
      expect(blocked(check(ambiguous)),
          'Confirm the character role before attaching.');
      final confirmed = check(ambiguous, roleConfirmed: true);
      expect((confirmed as AttachReady).character['role'], 'user');
      expect(blocked(check(card({...mara, 'role': 'npc'}))),
          'This card has a different role. Choose a matching card.');
    });

    test('only a missing name is not a blocking error', () {
      expect(
          check(card(mara, [
            {
              'code': 'missing_required_field',
              'field_path': 'character.name',
              'severity': 'error'
            }
          ])),
          isA<AttachReady>());
      expect(
          blocked(check(card(mara, [
            {'code': 'invalid_json', 'severity': 'error'}
          ]))),
          'Correct the errors in the source card and import it again.');
    });

    test('a reviewed name resolves only the missing-name diagnostic', () {
      final diagnostics = [
        CardDiagnostic.fromJson({
          'code': 'missing_required_field',
          'field_path': 'character.name',
          'severity': 'error'
        }),
        CardDiagnostic.fromJson({'code': 'invalid_json', 'severity': 'error'}),
      ];
      expect(
          CharacterImportService.afterNameReview(diagnostics, 'Mara')
              .map((d) => d.code),
          ['invalid_json']);
      expect(CharacterImportService.afterNameReview(diagnostics, ' '),
          hasLength(2));
    });
  });

  test('CharacterCard keeps the fields it does not model', () {
    final json = {
      'character': {'name': 'Mara'},
      'diagnostics': [
        {'code': 'ambiguous_role', 'extra': 1}
      ],
      'raw_content': '',
    };

    expect(CharacterCard.fromJson(json).toJson(), json);
  });
}
