import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../local_cache.dart';
import 'reply_report.dart';

/// Where reports of AI replies go (#656): the Worker in tools/report_worker,
/// on the developer's own Cloudflare account. Not a secret. A build given an
/// empty `AZERPG_REPORT_URL` only keeps reports on the device, and a Google
/// Play bundle of it is refused (tool/play_build).
const reportAddress = String.fromEnvironment(
  'AZERPG_REPORT_URL',
  defaultValue: 'https://azerpg-reports.azerpg.workers.dev',
);

/// The most reports kept on the device. The oldest sent ones go first.
const maxReports = 50;

/// What became of a report the player made.
enum ReportOutcome {
  /// The developer has it.
  sent,

  /// Kept on the device; sent when the app next starts.
  waiting,

  /// Kept on the device; this build has nowhere to send it, or it was turned
  /// down.
  kept,

  /// Neither kept nor sent.
  failed,
}

/// The player's reports: kept on this device first, then sent to the
/// developer. One that cannot be sent is tried again by [sendWaiting].
///
/// Only a report the player made is ever sent, and only what
/// [ReplyReport.toRequest] holds.
class ReplyReportService extends ChangeNotifier {
  ReplyReportService(
    this._cache, {
    required this._client,
    String address = reportAddress,
    this.timeout = const Duration(seconds: 15),
  }) : _address = _secure(address);

  /// The database setting they are kept under. Full backups and campaign
  /// exports leave it out.
  static const key = 'reply_reports';

  final LocalCacheStore _cache;
  final http.Client _client;
  final Uri? _address;
  final Duration timeout;

  List<ReplyReport> _reports = const [];
  Future<void>? _loading;
  Future<void> _work = Future.value();

  /// Whether this build has somewhere to send reports.
  bool get canSend => _address != null;

  /// The reports on this device, newest first, once [load] has run.
  List<ReplyReport> get reports => _reports;

  /// Whether the player reported [turnId] of [campaignId].
  bool isReported(String campaignId, String? turnId) =>
      turnId != null &&
      _reports.any(
        (report) => report.turnId == turnId && report.campaignId == campaignId,
      );

  /// Reads the stored reports, once.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final stored = await _cache.read(key);
      final decoded = stored == null ? null : jsonDecode(stored);
      if (decoded is! List) return;
      _reports = [for (final item in decoded) ?ReplyReport.fromJson(item)];
      notifyListeners();
    } catch (_) {
      // Unreadable reports are left out, as crash reports are.
    }
  }

  /// Keeps [report], then sends it.
  Future<ReportOutcome> submit(ReplyReport report) => _queue(() async {
    await load();
    final kept = await _save([report, ..._reports]);
    final result = await _send(report);
    if (result != report) await _replace(result);
    if (result.sent) return ReportOutcome.sent;
    if (!kept) return ReportOutcome.failed;
    return canSend && !result.refused
        ? ReportOutcome.waiting
        : ReportOutcome.kept;
  });

  /// Sends the reports that could not be sent before, oldest first. Stops at
  /// the first that still cannot be, as the rest would fail the same way.
  Future<void> sendWaiting() => _queue(() async {
    await load();
    if (!canSend) return;
    for (final report in _reports.reversed.toList()) {
      if (report.sent || report.refused) continue;
      final result = await _send(report);
      if (result == report) return;
      await _replace(result);
    }
  });

  /// Sends [id] again, also when it was turned down before. Whether the
  /// developer has it now.
  Future<bool> resend(String id) => _queue(() async {
    final report = _reports.where((report) => report.id == id).firstOrNull;
    if (report == null) return false;
    final result = await _send(report);
    if (result != report) await _replace(result);
    return result.sent;
  });

  /// Removes [id] from this device, and with it the mark in the story. What
  /// was sent stays with the developer.
  Future<void> remove(String id) => _queue(() async {
    await load();
    await _save([
      for (final report in _reports)
        if (report.id != id) report,
    ]);
  });

  /// [report] as sent or refused, or [report] itself when it has to wait.
  Future<ReplyReport> _send(ReplyReport report) async {
    final address = _address;
    if (address == null) return report;
    try {
      final response = await _client
          .post(
            address,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(report.toRequest()),
          )
          .timeout(timeout);
      final status = response.statusCode;
      if (status >= 200 && status < 300) {
        return report.copyWith(sent: true, refused: false);
      }
      // What the report itself caused. A limit, a wrong address or an outage
      // may clear.
      if (const {400, 413, 422}.contains(status)) {
        return report.copyWith(refused: true);
      }
    } catch (_) {
      // Offline or too slow: it waits.
    }
    return report;
  }

  Future<void> _replace(ReplyReport changed) => _save([
    for (final report in _reports) report.id == changed.id ? changed : report,
  ]);

  /// Shows [reports] and stores them; false when they could not be stored.
  Future<bool> _save(List<ReplyReport> reports) async {
    final kept = [...reports];
    while (kept.length > maxReports) {
      final sent = kept.lastIndexWhere((report) => report.sent);
      kept.removeAt(sent < 0 ? kept.length - 1 : sent);
    }
    _reports = List.unmodifiable(kept);
    notifyListeners();
    try {
      await _cache.write(
        key,
        jsonEncode([for (final report in kept) report.toJson()]),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Runs [action] after those before it, so none overwrites another's.
  Future<T> _queue<T>(Future<T> Function() action) {
    final next = _work.then((_) => action());
    _work = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// [address] when it is an https one, else null: a report may hold story
  /// text.
  static Uri? _secure(String address) {
    final uri = Uri.tryParse(address.trim());
    return uri != null && uri.isScheme('https') && uri.host.isNotEmpty
        ? uri
        : null;
  }
}
