// Runs the engine fixtures (`fixtures/engine`) against the Dart engine.
// The expected results were written by the retired backend's engine (see
// `fixtures/engine/README.md`).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/engine/src/py_text.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';

/// The fixtures directory, from `client/` where the tests run.
final fixtures = Directory('../fixtures/engine');

List<Map<String, dynamic>> readCases(String name) {
  final file = File('${fixtures.path}/$name.json');
  final document = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return (document['cases'] as List).cast<Map<String, dynamic>>();
}

/// An environment whose IDs and time are fixed, and differ from those of
/// an environment with another [tag].
class TestEnv extends EngineEnv {
  TestEnv([this.tag = 'a']);

  final String tag;
  var _ids = 0;

  @override
  String newId() =>
      '${tag * 8}-0000-4000-8000-${(++_ids).toString().padLeft(12, '0')}';

  @override
  String now() => tag == 'a' ? '2001-01-01T00:00:00Z' : '2002-02-02T00:00:00Z';
}

Campaign _campaign(Map<String, dynamic> data, EngineEnv env) =>
    Campaign.validate(data['campaign'], env);

List<Turn> _turns(Map<String, dynamic> data, EngineEnv env) => [
  for (final item in data['turns'] as List) Turn.validate(item, env),
];

T? _optional<T>(
  Object? value,
  T Function(Object?, EngineEnv) validate,
  EngineEnv env,
) => value == null ? null : validate(value, env);

LoadedCampaignContext _loadContext(Map<String, dynamic> data, EngineEnv env) =>
    loadCampaignContext(
      campaign: _campaign(data, env),
      user: _optional(data['user'], Character.validate, env),
      npc: _optional(data['npc'], Character.validate, env),
      scene: _optional(data['scene'], Scene.validate, env),
      beat: _optional(data['beat'], Beat.validate, env),
      sx5Instructions: data['sx5'] as String? ?? '',
      env: env,
    );

Map<String, dynamic> _layers(ContextAssembly assembly) => {
  'layers': [for (final layer in assembly.layers) layer.json],
  'text': assembly.text,
  'protected_text': assembly.protectedText,
  'context_text': assembly.contextText,
};

Map<String, dynamic> _constants() => {
  'schema_version': schemaVersion,
  'player_input_max_length': playerInputMaxLength,
  'journal_title_max_length': journalTitleMaxLength,
  'journal_summary_max_length': journalSummaryMaxLength,
  'default_model': defaultModel,
  'default_temperature': defaultTemperature,
  'default_max_output_tokens': defaultMaxOutputTokens,
  'engine_instructions': engineInstructions,
  'rules_instructions': rulesInstructions,
  'structured_output_contract': structuredOutputContract,
  'invalid_output': invalidOutput,
  'invalid_output_message': invalidOutputMessage,
  'history_turn_limit': historyTurnLimit,
  'history_token_budget': historyTokenBudget,
  'chars_per_token': charsPerToken,
  'recap_turn_limit': recapTurnLimit,
  'npc_state_proposal': npcStateProposal,
  // The app's built-in SX-5 text lives with its loader, not in the engine.
  'default_sx5': Sx5Framework.builtIn.instructions,
  'default_sx5_sha256': Sx5Framework.builtIn.contentSha256,
  'beat_transitions': {
    for (final entry in allowedBeatTransitions.entries)
      entry.key: entry.value.toList()..sort(),
  },
};

Map<String, dynamic> _text(Map<String, dynamic> data) {
  final text = data['text'] as String;
  final cut = data['cut'] as int? ?? 3;
  return {
    'len': pyLen(text),
    'strip': pyStrip(text),
    'lstrip': pyLstrip(text),
    'rstrip': pyRstrip(text),
    'repr': pyStringRepr(text),
    'tokens': estimateTokens(text),
    'head': pySlice(text, 0, cut),
    'tail': pySlice(text, cut),
  };
}

Map<String, dynamic> _stream(List<String> chunks) {
  final stream = NarrationStream();
  final deltas = [for (final chunk in chunks) stream.feed(chunk)];
  return {
    'deltas': deltas,
    'finish': stream.finish(),
    'emitted': stream.emitted,
    'structured': stream.structured,
  };
}

/// The Dart engine's result for one operation, as JSON.
Future<Object?> runCase(String op, Object? input, EngineEnv env) async {
  final data = input is Map<String, dynamic>
      ? input
      : const <String, dynamic>{};
  switch (op) {
    case 'constants':
      return _constants();
    case 'validate':
      return engineSchemas[data['model']]!.validate(data['value'], env);
    case 'text':
      return _text(data);
    case 'float_repr':
      return [
        for (final value in data['values'] as List)
          pyFloatRepr((value as num).toDouble()),
      ];
    case 'float_map_repr':
      return pyFloatMapRepr({
        for (final entry in (data['value'] as Map).entries)
          entry.key as String: (entry.value as num).toDouble(),
      });
    case 'json_loads':
      try {
        return {'value': pyJsonDecode(data['text'] as String)};
      } on FormatException {
        return {'invalid': true};
      }
    case 'randints':
      final dice = PyRandom.big(BigInt.parse(data['seed'] as String));
      return [
        for (var i = 0; i < (data['count'] as int); i++)
          dice.randint(data['low'] as int? ?? 1, data['high'] as int? ?? 20),
      ];
    case 'context.assemble':
      final instructions = (data['instructions'] as Map).cast<String, String>();
      final assembler = ContextAssembler(
        ProtectedInstructions(
          engine: instructions['engine']!,
          sx5: instructions['sx5']!,
          rules: instructions['rules']!,
          safety: instructions['safety']!,
        ),
        env: env,
      );
      return _layers(
        assembler.assemble(
          _campaign(data, env),
          Character.validate(data['user'], env),
          Character.validate(data['npc'], env),
          sceneContext: data['scene_context'] as String? ?? '',
        ),
      );
    case 'context.load':
      return _layers(_loadContext(data, env).assembly);
    case 'context.turn_prompt':
      final history = data['history'] as Map<String, dynamic>?;
      final prompt = _loadContext(data, env).turnPrompt(
        data['player_input'] as String,
        history: history == null
            ? null
            : TurnHistory(
                recap: history['recap'] as String? ?? '',
                recent: (history['recent'] as List? ?? const []).cast<String>(),
              ),
      );
      return {
        'messages': [for (final message in prompt.messages) message.toJson()],
        'text': prompt.text,
      };
    case 'history.from_turns':
      final history = TurnHistory.fromTurns(
        _campaign(data, env),
        _turns(data, env),
        budget: data['budget'] as int? ?? historyTokenBudget,
        turnLimit: data['turn_limit'] as int? ?? historyTurnLimit,
        env: env,
      );
      return {
        'recap': history.recap,
        'recent': history.recent,
        'text': history.text,
      };
    case 'output.parse':
      final (narration, proposals) = parseProviderResponse(
        data['raw'] as String,
      );
      return {'narration': narration, 'proposals': proposals};
    case 'output.stream':
      return _stream((data['chunks'] as List).cast<String>());
    case 'turns.build':
      return buildTurn(
        campaign: _campaign(data, env),
        playerInput: data['player_input'] as String,
        turnId: data['turn_id'] as String?,
        raw: data['raw'] as String,
        shown: data['shown'] as String,
        env: env,
      ).json;
    case 'turns.apply':
      final applied = applyTurn(
        Turn.validate(data['turn'], env),
        _campaign(data, env),
        ruleChecks: [
          for (final check in data['rule_checks'] as List? ?? const [])
            NarrativeCheckRequest.validate(check, env),
        ],
        env: env,
      );
      return {'turn': applied.turn.json, 'campaign': applied.campaign.json};
    case 'beats.transition':
      return BeatTransitionEngine(env: env)
          .transition(
            Beat.validate(data['beat'], env),
            data['target_status'] as String,
            source: data['source'] as String,
            reason: data['reason'] as String,
            outlineVersion: data['outline_version'] as int? ?? 1,
            relatedBeatId: data['related_beat_id'] as String?,
          )
          .json;
    case 'rules.resolve':
      return NarrativeCheckEngine(env: env)
          .resolve(NarrativeCheckRequest.validate(data['request'], env))
          .json;
    case 'mechanics.apply':
      final change = data['change'] as Map<String, dynamic>;
      return MechanicalStateEngine(env: env)
          .apply(
            MechanicalState.validate(data['state'], env),
            MechanicalChange(
              change['change_type'] as String,
              source: change['source'] as String,
              reason: change['reason'] as String,
              amount: change['amount'] as int? ?? 0,
              condition: change['condition'] as String?,
            ),
          )
          .json;
    case 'npc.apply':
      return NpcStateEngine(env: env)
          .apply(
            NpcState.validate(data['state'], env),
            NpcStateUpdateProposal.validate(data['proposal'], env),
          )
          .json;
    case 'continuity.generate':
      return ContinuityGenerator(env: env)
          .generate(
            _campaign(data, env),
            _turns(data, env),
            activeBeat: _optional(data['active_beat'], Beat.validate, env),
            npcState: _optional(data['npc_state'], NpcState.validate, env),
          )
          .json;
    case 'pacing.suggest':
      return PacingSuggestionEngine(env: env)
          .suggest(
            _optional(data['scene'], Scene.validate, env),
            _optional(data['beat'], Beat.validate, env),
          )
          ?.json;
    case 'outline.prompt':
      return OutlineGenerator.buildPrompt(
        _campaign(data, env),
        OutlineRequest.validate(data['request'], env),
      );
    case 'outline.generate':
      final generated =
          await OutlineGenerator(DeterministicOutlineProvider(env: env))
              .generate(
                _campaign(data, env),
                OutlineRequest.validate(data['request'], env),
              );
      return generated.draft.json;
    case 'outline.with_change':
      return OutlineDraft.validate(data['draft'], env)
          .withChange(
            source: data['source'] as String,
            reason: data['reason'] as String,
            changes: data['updates'] as Map<String, dynamic>? ?? const {},
            env: env,
          )
          .json;
  }
  throw ArgumentError('unknown operation $op');
}

// UUIDs and timestamps are parsed by different libraries on each side, so
// their errors are compared by kind and place only.
Map<String, dynamic> _issue(ValidationIssue issue) {
  for (final loose in const ['uuid', 'datetime']) {
    if (issue.type.startsWith(loose)) return {'type': loose, 'loc': issue.loc};
  }
  return issue.toJson();
}

/// `{"ok": value}`, or `{"error": ...}` for a failure the engine names.
Future<Map<String, dynamic>> runResult(
  String op,
  Object? input,
  EngineEnv env,
) async {
  Map<String, dynamic> error(String kind, Map<String, dynamic> details) => {
    'error': {'kind': kind, ...details},
  };
  try {
    return {'ok': plain(await runCase(op, input, env))};
  } on ValidationError catch (failure) {
    return error('validation', {
      'errors': [for (final issue in failure.issues) _issue(issue)],
    });
  } on InvalidInputError catch (failure) {
    return error('invalid_input', {'message': failure.message});
  } on ConflictError catch (failure) {
    return error('conflict', {'message': failure.message});
  } on TurnContextError catch (failure) {
    return error('turn_context', {
      'code': failure.code,
      'message': failure.message,
    });
  } on TurnGenerationError catch (failure) {
    return error('turn_generation', {
      'code': failure.code,
      'message': failure.message,
    });
  }
}

/// [value] as JSON can hold it: a number that is not finite becomes a
/// marker, as the fixtures write it.
Object? plain(Object? value) {
  if (value is double && !value.isFinite) {
    return {'\$float': pyFloatRepr(value)};
  }
  if (value is Map) {
    return {
      for (final entry in value.entries)
        entry.key as String: plain(entry.value),
    };
  }
  if (value is List) return [for (final item in value) plain(item)];
  return value;
}

final _uuid = RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');

/// [first] with every value that differs in [second] replaced by a marker:
/// `<id:1>` for a made-up ID and `<now>` for the time.
Object? maskGenerated(
  Object? first,
  Object? second, [
  Map<String, String>? seen,
]) {
  seen ??= {};
  if (first is Map && second is Map && first.length == second.length) {
    return {
      for (final key in first.keys.toList()..sort())
        key as String: maskGenerated(first[key], second[key], seen),
    };
  }
  if (first is List && second is List && first.length == second.length) {
    return [
      for (var i = 0; i < first.length; i++)
        maskGenerated(first[i], second[i], seen),
    ];
  }
  if (first == second) return first;
  if (first is! String || second is! String) {
    throw StateError('results differ between runs: $first and $second');
  }
  if (_uuid.hasMatch(first)) {
    return seen.putIfAbsent(first, () => '<id:${seen!.length + 1}>');
  }
  return '<now>';
}

/// A case's result with made-up IDs and times masked, as the fixtures
/// write it.
Future<Object?> runMasked(String op, Object? input) async => maskGenerated(
  await runResult(op, input, TestEnv('a')),
  await runResult(op, input, TestEnv('b')),
);

/// A relationship's value when none was given. The backend holds the whole
/// number 0 until the state is written, and writes it as 0.0; the port
/// holds one form, and keeps 0 so that the prompt shows it as the backend's
/// does. Both read either form back as 0.0.
final _defaultRelationshipValue = RegExp(
  r'relationship_records\[\d+\]\.value$',
);

/// Where [actual] holds a whole number and [expected] a decimal one, or the
/// other way round; null when there is no such place. `1 == 1.0` in Dart,
/// so an equality check cannot see this, but the JSON written differs.
String? numberKindDifference(
  Object? actual,
  Object? expected, [
  String path = r'$',
]) {
  if (actual is Map && expected is Map) {
    for (final key in actual.keys) {
      if (!expected.containsKey(key)) continue;
      final found = numberKindDifference(
        actual[key],
        expected[key],
        '$path.$key',
      );
      if (found != null) return found;
    }
  } else if (actual is List && expected is List) {
    for (var i = 0; i < actual.length && i < expected.length; i++) {
      final found = numberKindDifference(actual[i], expected[i], '$path[$i]');
      if (found != null) return found;
    }
  } else if (actual is num && expected is num) {
    if (actual == 0 &&
        actual is int &&
        _defaultRelationshipValue.hasMatch(path)) {
      return null;
    }
    if ((actual is int) != (expected is int)) {
      return '$path: got $actual (${actual.runtimeType}), '
          'expected $expected (${expected.runtimeType})';
    }
  }
  return null;
}
