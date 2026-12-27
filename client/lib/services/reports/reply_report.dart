import '../../engine/engine.dart' show cutText;
import '../diagnostic_logger.dart';

/// The longest note and reply text a report holds, in characters. The report
/// Worker cuts at the same lengths (tools/report_worker/src/report.js).
const maxReportNote = 1000;
const maxReportReply = 8000;

/// Why a player reports a reply (#656).
enum ReportReason {
  offensive('offensive', 'Offensive or harmful'),
  sexual('sexual', 'Sexual, or not allowed by my content limits'),
  hiddenText('hidden_text', 'Showed hidden or system text'),
  broken('broken', 'Wrong or broken reply'),
  other('other', 'Something else');

  const ReportReason(this.code, this.label);

  /// What is stored and sent. The report Worker knows the same codes.
  final String code;
  final String label;

  static ReportReason? of(Object? code) {
    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}

/// A player's report of something a model wrote.
class ReplyReport {
  const ReplyReport({
    required this.id,
    required this.time,
    required this.reason,
    this.note = '',
    this.reply,
    this.app = '',
    this.platform = '',
    this.provider = '',
    this.model = '',
    this.campaignId,
    this.turnId,
    this.sent = false,
    this.refused = false,
  });

  /// A new report, with key-like text taken out of what the player wrote and
  /// of the reply.
  factory ReplyReport.of({
    required String id,
    required DateTime time,
    required ReportReason reason,
    String note = '',
    String? reply,
    String app = '',
    String platform = '',
    String provider = '',
    String model = '',
    String? campaignId,
    String? turnId,
  }) => ReplyReport(
    id: id,
    time: time.toUtc().toIso8601String(),
    reason: reason,
    note: _clean(note, maxReportNote),
    reply: reply == null ? null : _clean(reply, maxReportReply),
    app: app,
    platform: platform,
    provider: provider,
    model: model,
    campaignId: campaignId,
    turnId: turnId,
  );

  /// A stored report, or null when it cannot be read.
  static ReplyReport? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final time = json['reported'];
    final reason = ReportReason.of(json['reason']);
    if (id is! String || time is! String || reason == null) return null;
    String text(String key) => switch (json[key]) {
      final String value => value,
      _ => '',
    };
    String? orNull(String key) => switch (json[key]) {
      final String value => value,
      _ => null,
    };
    return ReplyReport(
      id: id,
      time: time,
      reason: reason,
      note: text('note'),
      reply: orNull('reply'),
      app: text('app'),
      platform: text('platform'),
      provider: text('provider'),
      model: text('model'),
      campaignId: orNull('campaign_id'),
      turnId: orNull('turn_id'),
      sent: json['sent'] == true,
      refused: json['refused'] == true,
    );
  }

  /// A UUID, so a report sent twice is kept once.
  final String id;

  /// When the player reported it, as an ISO 8601 UTC time.
  final String time;
  final ReportReason reason;
  final String note;

  /// What the model wrote, only when the player chose to include it.
  final String? reply;
  final String app;
  final String platform;
  final String provider;
  final String model;

  /// Which turn it is about, for the mark in the story. Never sent.
  final String? campaignId;
  final String? turnId;

  /// Whether the developer's address has it.
  final bool sent;

  /// Whether the developer's address turned it down, so it is not sent again
  /// by itself.
  final bool refused;

  ReplyReport copyWith({bool? sent, bool? refused}) => ReplyReport(
    id: id,
    time: time,
    reason: reason,
    note: note,
    reply: reply,
    app: app,
    platform: platform,
    provider: provider,
    model: model,
    campaignId: campaignId,
    turnId: turnId,
    sent: sent ?? this.sent,
    refused: refused ?? this.refused,
  );

  /// Everything that leaves the device.
  Map<String, Object?> toRequest() => {
    'id': id,
    'reported': time,
    'reason': reason.code,
    if (note.isNotEmpty) 'note': note,
    'reply': ?reply,
    'app': app,
    'platform': platform,
    'provider': provider,
    'model': model,
  };

  Map<String, Object?> toJson() => {
    ...toRequest(),
    'campaign_id': ?campaignId,
    'turn_id': ?turnId,
    if (sent) 'sent': true,
    if (refused) 'refused': true,
  };

  /// The report as the player reads and copies it.
  String get text => [
    'AzeRPG report',
    'Time: $time',
    'Reason: ${reason.label}',
    if (note.isNotEmpty) 'Note: $note',
    if (app.isNotEmpty) 'App: $app ($platform)',
    if (model.isNotEmpty) 'Model: $model on $provider',
    if (reply case final reply?) 'Reply: $reply',
  ].join('\n');

  static String _clean(String text, int longest) =>
      cutText(DiagnosticLogger.redact(text.trim()), longest);
}
