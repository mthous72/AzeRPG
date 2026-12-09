import 'dart:convert';
import 'dart:math';

import '../local_cache.dart';

/// One line of a conversation: the player's action or the narration.
class ConversationMessage {
  const ConversationMessage({required this.text, required this.isPlayer});
  final String text;
  final bool isPlayer;

  factory ConversationMessage.fromJson(Map<String, dynamic> json) =>
      ConversationMessage(
          text: json['text'] as String, isPlayer: json['player'] as bool);

  Map<String, dynamic> toJson() => {'text': text, 'player': isPlayer};
}

/// A turn the player sent that has not been confirmed saved: its ID and the
/// action, so it can be retried with the same ID after a restart.
typedef PendingTurn = ({String? turnId, String? input});

/// What is shown when the campaign server cannot be reached.
class ConversationHistory {
  const ConversationHistory({
    required this.messages,
    required this.recap,
    this.pending = (turnId: null, input: null),
  });

  final List<ConversationMessage> messages;
  final String recap;
  final PendingTurn pending;
}

/// One campaign's conversation history and pending turn, kept in the
/// [LocalCacheStore] so play can recover offline and after a restart.
class ConversationCache {
  ConversationCache(this._store, this.campaignId);

  final LocalCacheStore _store;
  final String campaignId;

  String get _historyKey => 'campaign_history_$campaignId';
  String get _pendingKey => 'campaign_pending_$campaignId';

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

  /// The cached history, or null when there is none or it cannot be read.
  Future<ConversationHistory?> readHistory() async {
    try {
      final raw = await _store.read(_historyKey);
      if (raw == null) return null;
      final cached = jsonDecode(raw) as Map<String, dynamic>;
      return ConversationHistory(
        messages: [
          for (final item in cached['messages'] as List<dynamic>)
            ConversationMessage.fromJson(item as Map<String, dynamic>),
        ],
        recap: cached['recap'] as String? ?? '',
        pending: (
          turnId: cached['pendingTurnId'] as String?,
          input: cached['pendingInput'] as String?,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Saves [history]; false when it could not be saved.
  Future<bool> saveHistory(ConversationHistory history) => _write(_historyKey, {
        'messages': [for (final m in history.messages) m.toJson()],
        'recap': history.recap,
        'pendingInput': history.pending.input,
        'pendingTurnId': history.pending.turnId,
      });

  Future<bool> _write(String key, Map<String, Object?> value) async {
    try {
      await _store.write(key, jsonEncode(value));
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// A new random (version 4) UUID for a turn, so a retry can be matched to
/// the turn it repeats.
String newTurnId([Random? random]) {
  final source = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => source.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
