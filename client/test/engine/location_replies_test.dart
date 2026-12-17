// Recorded model replies drive the location proposals across a run of
// turns (#346): a place is created, updated by an alias, revealed, and
// refused. A hidden place's name and description reach only the protected
// instructions.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/turn_replies.dart';
import 'support.dart';

/// Turn 1: the harbour, its tavern and a hidden shrine to the south.
const createReply = r'''
{"narration": "Saltmarsh huddles by the grey sea. Ari ducks into the Rusty Anchor.",
 "proposals": [
  {"type": "location", "updates": {"name": "Saltmarsh", "kind": "settlement",
    "description": "A fishing town on the grey coast.", "visibility": "player",
    "discovery": "visited"}, "reason": "Ari arrived."},
  {"type": "location", "updates": {"name": "The Rusty Anchor", "aliases": ["the tavern"],
    "kind": "building", "building_type": "tavern", "parent": "Saltmarsh",
    "description": "A tavern by the docks.", "visibility": "player",
    "discovery": "visited"}, "reason": "Ari went inside."},
  {"type": "location", "updates": {"name": "The Drowned Shrine",
    "description": "A shrine the tide covers.",
    "links": [{"to": "Saltmarsh", "direction": "north", "distance": "far"}],
    "visibility": "director"}, "reason": "The innkeeper hides it."},
  {"type": "memory", "updates": {"character": "Edrin", "content": "Ari came in."},
    "reason": "Edrin saw."}
 ]}
''';

/// Turn 2: the tavern, by its other name.
const aliasReply = r'''
{"narration": "The tavern fills with pipe smoke.",
 "proposals": [
  {"type": "location", "updates": {"name": "the tavern",
    "description": "A low, smoky room by the docks."}, "reason": "It is smoky."}
 ]}
''';

/// Turn 3: the shrine is told of.
const revealReply = r'''
{"narration": "The innkeeper whispers of a shrine the sea swallowed.",
 "proposals": [
  {"type": "location", "updates": {"name": "drowned shrine", "visibility": "player"},
   "reason": "Ari was told."}
 ]}
''';

/// Turn 4: a contradiction, a clashing alias, a place with no name, a
/// name too long for a place, and one place too many.
final rejectReply =
    r'''
{"narration": "Ari walks the harbour road.",
 "proposals": [
  {"type": "location", "updates": {"name": "Saltmarsh",
    "links": [{"to": "The Drowned Shrine", "direction": "north"}]}, "reason": "Wrong way."},
  {"type": "location", "updates": {"name": "The Salt Cellar", "aliases": ["the tavern"],
    "visibility": "player"}, "reason": "A second tavern."},
  {"type": "location", "updates": {"name": ""}, "reason": "Odd."},
  {"type": "location", "updates": {"name": "LONG_NAME"},
   "reason": "Edrin runs it."},
  {"type": "location", "updates": {"name": "The Ferry Landing"}, "reason": "A dock."},
  {"type": "location", "updates": {"name": "The Old Road", "kind": "wilderness"},
   "reason": "A road."},
  {"type": "location", "updates": {"name": "The Lighthouse"}, "reason": "Far off."}
 ]}
'''
        .replaceFirst('LONG_NAME', 'Ferry ${'x' * 294}');

/// Text from [rejectReply] no problem may quote.
const replyWords = [
  'saltmarsh',
  'shrine',
  'cellar',
  'tavern',
  'watchtower',
  'ferry',
  'edrin',
  'owner',
  'landing',
  'road',
  'lighthouse',
  'region',
  'north',
];

final campaign = Campaign.validate({
  'id': 'cccccccc-0000-4000-8000-000000000001',
  'title': 'Ash Coast',
  'user_character_id': 'pc',
  'primary_npc_id': 'npc',
});

final ari = Character.validate({
  'id': 'pc',
  'name': 'Ari',
  'role': 'user',
  'description': '',
});
final edrin = Character.validate({
  'id': 'npc',
  'name': 'Edrin',
  'role': 'npc',
  'description': '',
});

/// The narration of a recorded reply, as the player was shown it.
String narrationOf(String raw) => parseProviderResponse(raw).$1;

void main() {
  final env = TestEnv();

  Turn played(String raw, {required String id}) => buildTurn(
    campaign: campaign,
    playerInput: 'look around',
    raw: raw,
    shown: narrationOf(raw),
    turnId: id,
    env: env,
  );

  /// [before] with [changes]' rows saved over it, as the store would.
  List<Location> after(List<Location> before, LocationChanges changes) {
    final saved = {for (final row in changes.rows) row.id: row};
    return [
      for (final location in before) saved.remove(location.id) ?? location,
      ...saved.values,
    ];
  }

  List<String> locationIds(Turn turn) => [
    for (final proposal in turn.proposedUpdates)
      if (proposal.type == locationProposal) proposal.id,
  ];

  test('replies create, update by alias, reveal and refuse places', () {
    // 1. Create.
    final first = played(createReply, id: 'turn-1');
    final created = applyLocationProposals(first, env: env);
    expect(created.rejected, isEmpty);
    expect(created.appliedIds, locationIds(first));
    final [saltmarsh, anchor, shrine] = created.created;
    expect(saltmarsh.name, 'Saltmarsh');
    expect(anchor.parentId, saltmarsh.id);
    expect(anchor.buildingType, BuildingType.tavern);
    expect(anchor.aliases, ['the tavern']);
    expect(shrine.playerVisible, isFalse);
    expect(shrine.links.single.to, saltmarsh.id);
    for (final place in created.created) {
      expect(place.position, isNotNull, reason: place.name);
      expect(place.sourceTurnId, 'turn-1');
    }
    expect(created.summaries, [
      'New place: Saltmarsh',
      'New place: The Rusty Anchor',
    ]);
    var places = after(const [], created);
    expect(places, hasLength(3));

    // 2. Update by alias.
    final updated = applyLocationProposals(
      played(aliasReply, id: 'turn-2'),
      existing: places,
      env: env,
    );
    expect(updated.created, isEmpty);
    final tavern = updated.updated.single;
    expect(tavern.id, anchor.id);
    expect(tavern.name, 'The Rusty Anchor');
    expect(tavern.description, 'A low, smoky room by the docks.');
    expect(
      (tavern.position!.x, tavern.position!.y),
      (anchor.position!.x, anchor.position!.y),
    );
    expect(tavern.sourceTurnId, 'turn-1');
    expect(updated.summaries, isEmpty);
    places = after(places, updated);
    expect(places, hasLength(3));

    // 3. Reveal.
    final revealed = applyLocationProposals(
      played(revealReply, id: 'turn-3'),
      existing: places,
      env: env,
    );
    expect(revealed.revealedIds, {shrine.id});
    expect(revealed.summaries, ['Place revealed: The Drowned Shrine']);
    places = after(places, revealed);
    expect(places.every((place) => place.playerVisible), isTrue);

    // 4. Reject.
    final fourth = played(rejectReply, id: 'turn-4');
    final refused = applyLocationProposals(fourth, existing: places, env: env);
    final ids = locationIds(fourth);
    expect(refused.appliedIds, [ids[1], ids[4], ids[5]]);
    expect(
      [for (final rejected in refused.rejected) rejected.proposal.id],
      [ids[0], ids[2], ids[3], ids[6]],
    );
    expect(
      [for (final rejected in refused.rejected) rejected.problem],
      [
        'it changes nothing',
        'it names no place',
        'not a valid change',
        'more than 3 in a turn',
      ],
    );
    expect(refused.created.first.name, 'The Salt Cellar');
    expect(refused.created.first.aliases, isEmpty);
    expect(
      [for (final part in refused.dropped) part.problem],
      ['it contradicts the map', 'another place has it'],
    );
    expect(refused.warnings, [
      const ContinuityWarning(
        'The story put The Drowned Shrine north of Saltmarsh, but the map '
        'has it south; the map was kept.',
        source: WarningSource.engine,
      ),
    ]);
    for (final problem in [
      for (final rejected in refused.rejected) rejected.problem,
      for (final part in refused.dropped) part.problem,
    ]) {
      for (final word in replyWords) {
        expect(
          problem.toLowerCase(),
          isNot(contains(word)),
          reason: '"$problem" quotes the reply',
        );
      }
    }
    // The stored places were not touched.
    expect(refused.updated, isEmpty);

    // 5. A loose reply, as a less exact model writes it (#407).
    final raw = novaLooseFieldsReply();
    final reply = readTurnReply(raw);
    final loose = applyLocationProposals(
      buildTurn(
        campaign: campaign,
        playerInput: 'look around',
        raw: raw,
        shown: reply.narration,
        turnId: 'turn-5',
        env: env,
        parsed: (narration: reply.narration, proposals: reply.proposals),
      ),
      // A new campaign's harbour, so the tavern is new.
      existing: [
        Location.validate({
          'name': 'Saltmarsh',
          'source': LocationSource.card,
          'visibility': Visibility.player,
        }, env),
      ],
      env: env,
    );
    expect(loose.rejected, isEmpty);
    final looseAnchor = loose.created.single;
    expect(looseAnchor.name, rustyAnchor);
    expect(looseAnchor.kind, LocationKind.building);
    expect(looseAnchor.buildingType, BuildingType.tavern);
    expect(looseAnchor.playerVisible, isTrue);
    expect(looseAnchor.discovery, LocationDiscovery.visited);
    expect(looseAnchor.links.single.direction, CompassDirection.northEast);
    expect(loose.summaries, ['New place: $rustyAnchor']);
  });

  group('a hidden place', () {
    const hiddenName = 'Vault of Ashes';
    const hiddenText = 'sealed beneath the chapel';
    final chapel = Location.validate({
      'id': '00000000-0000-4000-8000-000000000001',
      'name': 'The Chapel',
      'source': LocationSource.card,
      'visibility': Visibility.player,
      'links': [
        {'to': '00000000-0000-4000-8000-000000000002', 'direction': 'south'},
      ],
    }, env);
    final vault = Location.validate({
      'id': '00000000-0000-4000-8000-000000000002',
      'name': hiddenName,
      'description': hiddenText,
      'source': LocationSource.card,
      'visibility': Visibility.director,
    }, env);
    final map = LocationMap([chapel, vault]);

    test('is only in the protected instructions', () {
      final context = loadCampaignContext(
        campaign: campaign,
        user: ari,
        npc: edrin,
        sx5Instructions: 'SX-5',
        locations: true,
        knownPlaces: knownPlacesText(map),
        hiddenPlaces: hiddenPlacesText(map),
      );

      final assembly = context.assembly;
      expect(assembly.protectedText, contains(hiddenName));
      expect(assembly.protectedText, contains(hiddenText));
      expect(assembly.contextText, isNot(contains(hiddenName)));
      expect(assembly.contextText, isNot(contains(hiddenText)));
      expect(assembly.contextText, contains('Known places:\n- The Chapel'));
      for (final message in context.turnPrompt('look').messages) {
        final hidden = message.role != 'system';
        expect(message.content.contains(hiddenName), !hidden);
        expect(message.content.contains(hiddenText), !hidden);
      }
      // The chapel's line does not name its hidden neighbour.
      expect(knownPlacesText(map), 'Known places:\n- The Chapel (other)');
    });

    test('is never told of when a turn touches it', () {
      final changes = applyLocationProposals(
        Turn.validate({
          'id': 'turn-1',
          'campaign_id': campaign.id,
          'player_input': 'look',
          'narration': 'Dust.',
          'proposed_updates': [
            {
              'type': 'location',
              'updates': {
                'name': hiddenName,
                'discovery': 'visited',
                'links': [
                  {'to': 'The Chapel', 'direction': 'south'},
                ],
              },
            },
          ],
        }),
        existing: map.locations,
        env: env,
      );

      expect(changes.appliedIds, hasLength(1));
      expect(changes.contradictions, hasLength(1));
      expect(changes.summaries, isEmpty);
      expect(changes.warnings, isEmpty);
      for (final line in [
        ...changes.summaries,
        for (final warning in changes.warnings) warning.message,
      ]) {
        expect(line, isNot(contains(hiddenName)));
        expect(line, isNot(contains(hiddenText)));
      }
    });
  });
}
