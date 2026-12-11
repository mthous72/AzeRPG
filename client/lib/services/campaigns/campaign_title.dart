import '../engine_campaign.dart' show engineTitle;

/// A simple-mode campaign's title from its cards' names (#432): "Aria's
/// story", "Aria & Brann", "Aria, Brann & Cora", "Aria, Brann & 2 more".
/// [player] is the player character's name and [npcs] the NPCs' names, the
/// main NPC first. The title is trimmed and cut to 200 characters.
String defaultCampaignTitle(String player, List<String> npcs) {
  final p = player.trim();
  final n = [for (final name in npcs) name.trim()];
  final title = switch (n.length) {
    0 => "$p's story",
    1 => '$p & ${n[0]}',
    2 => '$p, ${n[0]} & ${n[1]}',
    _ => '$p, ${n[0]} & ${n.length - 1} more',
  };
  return engineTitle(title, 'New campaign');
}
