import 'dart:convert';

import '../local_cache.dart';

/// One line of a conversation: the player's action, the narration, the
/// result of a narrative check rolled between the two, or a continuity
/// warning after the narration.
class ConversationMessage {
  const ConversationMessage(
      {required this.text,
      required this.isPlayer,
      this.isCheck = false,
      this.isWarning = false});
  final String text;
  final bool isPlayer;

  /// Whether this is the result of a check, not story text.
  final bool isCheck;

  /// Whether this is a continuity warning, not story text.
  final bool isWarning;

  factory ConversationMessage.fromJson(Map<String, dynamic> json) =>
      ConversationMessage(
          text: json['text'] as String,
          isPlayer: json['player'] as bool,
          isCheck: json['check'] == true,
          isWarning: json['warning'] == true);

  Map<String, dynamic> toJson() => {
        'text': text,
        'player': isPlayer,
        if (isCheck) 'check': true,
        if (isWarning) 'warning': true,
      };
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

  /// The settings key that holds [campaignId]'s conversation history.
  static String historyKey(String campaignId) => 'campaign_history_$campaignId';

  /// The settings key that holds [campaignId]'s pending turn.
  static String pendingKey(String campaignId) => 'campaign_pending_$campaignId';

  /// The settings keys of [campaignId]'s play on this device: its history
  /// and pending turn. A snapshot restore and a Replace import delete them,
  /// so an old turn is not offered again; the player's preferences for the
  /// campaign are kept (#555).
  static Set<String> playKeys(String campaignId) =>
      {historyKey(campaignId), pendingKey(campaignId)};

  String get _historyKey => historyKey(campaignId);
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
