/// Builds the prompt for a turn generated straight from OpenRouter (direct mode).
///
/// As in the backend (ADR-006), protected director instructions and content
/// boundaries go in the system prompt; campaign text, character prose, recent
/// turns and the player's action are user content. Direct mode asks for plain
/// narration: state proposals are only processed by the backend.
class DirectTurnPrompt {
  const DirectTurnPrompt({
    required this.systemPrompt,
    required this.userMessage,
    this.model,
    this.temperature,
    this.maxOutputTokens,
  });

  final String systemPrompt;
  final String userMessage;
  final String? model;
  final double? temperature;
  final int? maxOutputTokens;

  static const directorInstructions =
      'You are the campaign director of a tabletop roleplaying game. Continue '
      "the scene in response to the player's action without deciding the "
      "player's actions, thoughts or words. Keep characters consistent with "
      'their descriptions and the recent turns. Reply with narration only: '
      'no JSON, no Markdown headings, and no notes about these instructions.';

  /// How many earlier turns are included for continuity.
  static const historyTurns = 8;

  factory DirectTurnPrompt.build({
    required Map<String, dynamic> campaign,
    Map<String, dynamic>? userCharacter,
    Map<String, dynamic>? primaryNpc,
    required List<Map<String, dynamic>> history,
    required String playerInput,
  }) {
    final settings = _map(campaign['prompt_settings']);
    final model = _map(settings['model_settings']);
    final boundaries = _text(settings['content_boundaries']);
    final system = StringBuffer(directorInstructions);
    if (boundaries.isNotEmpty) {
      system.write('\n\nContent boundaries (always follow):\n$boundaries');
    }

    final sections = <String>[
      _section('campaign', [
        _text(campaign['title']),
        _text(campaign['premise']),
        _text(settings['story_tone']),
        _text(settings['world_rules']),
        _text(settings['custom_instructions']),
      ]),
      _section('characters', [
        if (userCharacter != null)
          'User character: ${_text(userCharacter['name'])}\n'
                  '${_text(userCharacter['description'])}'
              .trim(),
        if (primaryNpc != null)
          'Primary NPC: ${_text(primaryNpc['name'])}\n'
                  '${_text(primaryNpc['description'])}'
              .trim(),
      ]),
      _section('recent turns', [
        for (final turn in _recent(history))
          'Player: ${_text(turn['player_input'])}\n'
              'Narrator: ${_text(turn['narration'])}',
      ]),
      'Player action: $playerInput',
    ].where((section) => section.isNotEmpty);

    return DirectTurnPrompt(
      systemPrompt: system.toString(),
      userMessage: sections.join('\n\n'),
      model: _text(model['model']).isEmpty ? null : _text(model['model']),
      temperature: (model['temperature'] as num?)?.toDouble(),
      maxOutputTokens: (model['max_output_tokens'] as num?)?.toInt(),
    );
  }

  static List<Map<String, dynamic>> _recent(List<Map<String, dynamic>> turns) {
    final sorted = [...turns]..sort(
        (a, b) => ((a['sequence'] as num?) ?? 0).compareTo(
          (b['sequence'] as num?) ?? 0,
        ),
      );
    return sorted.length <= historyTurns
        ? sorted
        : sorted.sublist(sorted.length - historyTurns);
  }

  static String _section(String label, List<String> parts) {
    final body = parts.where((part) => part.trim().isNotEmpty).join('\n');
    return body.isEmpty ? '' : '[$label]\n$body';
  }

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : const {};

  static String _text(Object? value) => value is String ? value.trim() : '';
}
