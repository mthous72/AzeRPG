import 'campaign_prompt_settings.dart';
import 'json_coerce.dart';
import 'turns/turn_record.dart';

/// Builds the prompt for a turn generated straight from OpenRouter (direct mode).
///
/// As in the backend (ADR-006), protected director instructions, the SX-5
/// framework and content boundaries go in the system prompt; campaign text,
/// character prose, recent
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
    required List<TurnRecord> history,
    required String playerInput,
    String sx5Instructions = '',
  }) {
    final settings =
        CampaignPromptSettings.fromJson(jsonMap(campaign['prompt_settings']));
    final model = settings.modelSettings;
    final boundaries = settings.contentBoundaries.trim();
    final system = StringBuffer(directorInstructions);
    if (sx5Instructions.trim().isNotEmpty) {
      system.write('\n\n[sx5]\n${sx5Instructions.trim()}');
    }
    if (boundaries.isNotEmpty) {
      system.write('\n\nContent boundaries (always follow):\n$boundaries');
    }

    final sections = <String>[
      _section('campaign', [
        jsonText(campaign['title']),
        jsonText(campaign['premise']),
        settings.storyTone.trim(),
        settings.worldRules.trim(),
        settings.customInstructions.trim(),
      ]),
      _section('characters', [
        if (userCharacter != null)
          'User character: ${jsonText(userCharacter['name'])}\n'
                  '${jsonText(userCharacter['description'])}'
              .trim(),
        if (primaryNpc != null)
          'Primary NPC: ${jsonText(primaryNpc['name'])}\n'
                  '${jsonText(primaryNpc['description'])}'
              .trim(),
      ]),
      _section('recent turns', [
        for (final turn in _recent(history))
          'Player: ${turn.playerInput.trim()}\n'
              'Narrator: ${turn.narration.trim()}',
      ]),
      'Player action: $playerInput',
    ].where((section) => section.isNotEmpty);

    return DirectTurnPrompt(
      systemPrompt: system.toString(),
      userMessage: sections.join('\n\n'),
      model: model.model?.trim(),
      temperature: model.temperature,
      maxOutputTokens: model.maxOutputTokens,
    );
  }

  static List<TurnRecord> _recent(List<TurnRecord> turns) {
    final sorted = [...turns]
      ..sort((a, b) => (a.sequence ?? 0).compareTo(b.sequence ?? 0));
    return sorted.length <= historyTurns
        ? sorted
        : sorted.sublist(sorted.length - historyTurns);
  }

  static String _section(String label, List<String> parts) {
    final body = parts.where((part) => part.trim().isNotEmpty).join('\n');
    return body.isEmpty ? '' : '[$label]\n$body';
  }
}
