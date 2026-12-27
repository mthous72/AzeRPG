import '../campaign_setting_keys.dart';

import 'dart:convert';

import '../../engine/engine.dart' show stripSpeakerTags;
import '../local_cache.dart';

/// One line of a conversation: the player's action, the narration, the
/// result of a narrative check rolled between the two, or a continuity
/// warning after the narration.
class ConversationMessage {
  const ConversationMessage({
    required this.text,
    required this.isPlayer,
    this.isCheck = false,
    this.isWarning = false,
    this.turnId,
    String? source,
  }) : source = source ?? text;

  /// Story text as stored, with its hidden speaker tags (#895): shown
  /// without them, and kept whole for attribution.
  factory ConversationMessage.story(String stored, {String? turnId}) =>
      ConversationMessage(
        text: stripSpeakerTags(stored),
        isPlayer: false,
        turnId: turnId,
        source: stored,
      );

  /// What the player reads, copies, hears and exports. Never holds a tag.
  final String text;

  /// [text] as stored: with the speaker tags, for narration.
  final String source;
  final bool isPlayer;

  /// Whether this is the result of a check, not story text.
  final bool isCheck;

  /// Whether this is a continuity warning, not story text.
  final bool isWarning;

  /// The saved turn a narration belongs to, for a report of it (#656).
  final String? turnId;

  factory ConversationMessage.fromJson(Map<String, dynamic> json) =>
      ConversationMessage(
        text: stripSpeakerTags(json['text'] as String),
        source: json['source'] as String?,
        isPlayer: json['player'] as bool,
        isCheck: json['check'] == true,
        isWarning: json['warning'] == true,
      );

  Map<String, dynamic> toJson() => {
    'text': text,
    if (source != text) 'source': source,
    'player': isPlayer,
    if (isCheck) 'check': true,
    if (isWarning) 'warning': true,
  };
}

/// A turn the player sent that has not been confirmed saved: its ID and the
/// action, so it can be retried with the same ID after a restart.
typedef PendingTurn = ({String? turnId, String? input});

/// One campaign's conversation history and pending turn, kept in the
/// [LocalCacheStore] so play can recover offline and after a restart.
class ConversationCache {
  ConversationCache(this._store, this.campaignId);

  final LocalCacheStore _store;
  final String campaignId;

  /// The settings key that holds [campaignId]'s pending turn.
  static String pendingKey(String campaignId) =>
      CampaignSettingKeys.pending.of(campaignId);

  String get _pendingKey => pendingKey(campaignId);

  /// The pending turn, or null when there is none or it cannot be read.
  Future<PendingTurn?> readPending() async {
    try {
      final raw = await _store.read(_pendingKey);
      if (raw == null) return null;
      final pending = jsonDecode(raw) as Map<String, dynamic>;
      return (
        turnId: pending['turnId'] as String?,
        input: pending['input'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// Saves [pending]; false when it could not be saved.
  Future<bool> savePending(PendingTurn pending) =>
      _write(_pendingKey, {'turnId': pending.turnId, 'input': pending.input});

  Future<bool> _write(String key, Map<String, Object?> value) async {
    try {
      await _store.write(key, jsonEncode(value));
      return true;
    } catch (_) {
      return false;
    }
  }
}
