/// Telling a provider's free limit apart from other failures (#448, epic
/// #449): which replies mean "too many requests" or "quota used up", when
/// the provider says to retry, and the catalog's limits in plain words.
///
/// Nothing here keeps or logs a reply's body: it is only read to classify
/// the failure. The player's message is fixed text (`user_messages.dart`).
library;

/// What kind of free limit a provider reported.
enum LimitKind {
  /// Too many requests in a short time, such as a per-minute limit.
  rate,

  /// A daily, monthly or credit quota is used up.
  quota;

  /// The error category a failure of this kind is logged with.
  String get code => switch (this) {
        rate => 'provider_rate_limited',
        quota => 'provider_quota_exhausted',
      };
}

/// The [LimitKind] an HTTP error [status] with [body] reports, or null when
/// it is not clearly a rate or quota limit.
///
/// Conservative on purpose: every 429 is a limit (a quota when its body
/// says so); a 402 or 403 is one only when its body names a quota or a rate
/// limit, so a rejected key (403) or an account with no credit (402) keeps
/// its own message.
LimitKind? limitKindOf(int status, String body) {
  final text = body.toLowerCase();
  if (status == 429) {
    return _namesQuota(text) ? LimitKind.quota : LimitKind.rate;
  }
  if (status == 402 || status == 403) {
    if (_namesQuota(text)) return LimitKind.quota;
    if (_namesRateLimit(text)) return LimitKind.rate;
  }
  return null;
}

/// The [LimitKind] of an `error` object sent inside a stream, or null when
/// it is not clearly a limit: its `code` is 429, or its code, type or
/// status names a rate limit or a quota.
LimitKind? streamErrorLimitKind(Object? error) {
  if (error is! Map) return null;
  final code = error['code'];
  final words = [
    for (final field in [code, error['type'], error['status']])
      if (field is String) field.toLowerCase(),
  ].join(' ');
  final message = error['message'];
  final text = message is String ? message.toLowerCase() : '';
  final status = code is int ? code : int.tryParse('$code');
  if (status == 429 || _namesRateLimit(words) || _namesQuota(words)) {
    return _namesQuota('$words $text') ? LimitKind.quota : LimitKind.rate;
  }
  return null;
}

bool _namesQuota(String text) =>
    text.contains('quota') ||
    text.contains('resource_exhausted') ||
    text.contains('per-day') ||
    text.contains('per day') ||
    text.contains('daily');

bool _namesRateLimit(String text) =>
    text.contains('rate limit') ||
    text.contains('rate_limit') ||
    text.contains('ratelimit') ||
    text.contains('too many requests');

/// The wait a `Retry-After` header [value] asks for: whole seconds, or an
/// HTTP date (`Wed, 21 Oct 2026 07:28:00 GMT`) measured from [now]. Null
/// when it is missing, unreadable, or further off than a week. A date in
/// the past is no wait.
Duration? parseRetryAfter(String? value, {DateTime? now}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  Duration? wait;
  if (RegExp(r'^\d{1,9}$').hasMatch(text)) {
    wait = Duration(seconds: int.parse(text));
  } else if (_httpDate(text) case final date?) {
    wait = date.difference((now ?? DateTime.now()).toUtc());
    if (wait.isNegative) wait = Duration.zero;
  }
  if (wait == null || wait > const Duration(days: 7)) return null;
  return wait;
}

final _httpDatePattern = RegExp(
    r'^[A-Za-z]{3}, (\d{1,2}) ([A-Za-z]{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$');

const _monthNames = [
  'jan',
  'feb',
  'mar',
  'apr',
  'may',
  'jun',
  'jul',
  'aug',
  'sep',
  'oct',
  'nov',
  'dec',
];

/// An IMF-fixdate (RFC 9110), the form `Retry-After` dates take, as UTC.
DateTime? _httpDate(String text) {
  final match = _httpDatePattern.firstMatch(text);
  if (match == null) return null;
  final month = _monthNames.indexOf(match.group(2)!.toLowerCase()) + 1;
  if (month == 0) return null;
  return DateTime.utc(
    int.parse(match.group(3)!),
    month,
    int.parse(match.group(1)!),
    int.parse(match.group(4)!),
    int.parse(match.group(5)!),
    int.parse(match.group(6)!),
  );
}

/// A provider's free limits as the bundled catalog states them (#443).
class ProviderLimits {
  const ProviderLimits({this.rate = '', this.quota = ''});

  /// None known, as for OpenRouter without a catalog or a custom provider.
  static const none = ProviderLimits();

  /// The catalog's `rate_limit`, such as `30 RPM; 8K TPM`.
  final String rate;

  /// The catalog's `quota`, such as `1,000 requests/day`.
  final String quota;

  bool get isEmpty => rate.trim().isEmpty && quota.trim().isEmpty;

  /// Both, in plain words and joined with "; ", or empty when none is known.
  String get plain => [
        for (final text in [rate, quota])
          if (text.trim().isNotEmpty) plainWording(text.trim()),
      ].join('; ');
}

/// [text] with rate-limit shorthand in plain words: "30 RPM" becomes
/// "30 requests a minute", "1,000 requests/day" "1,000 requests a day".
String plainWording(String text) {
  var result = text;
  for (final (pattern, words) in _plainWords) {
    result = result.replaceAll(pattern, words);
  }
  return result;
}

final _plainWords = [
  (RegExp(r'\bRPM\b'), 'requests a minute'),
  (RegExp(r'\bRPD\b'), 'requests a day'),
  (RegExp(r'\bRPS\b'), 'requests a second'),
  (RegExp(r'\bTPM\b'), 'tokens a minute'),
  (RegExp(r'\bTPD\b'), 'tokens a day'),
  (RegExp(r'(?<=\w)\s?/\s?(?:minute|min)\b'), ' a minute'),
  (RegExp(r'(?<=\w)\s?/\s?(?:hour|hr)\b'), ' an hour'),
  (RegExp(r'(?<=\w)\s?/\s?(?:second|sec)\b'), ' a second'),
  (RegExp(r'(?<=\w)\s?/\s?day\b'), ' a day'),
  (RegExp(r'(?<=\w)\s?/\s?week\b'), ' a week'),
  (RegExp(r'(?<=\w)\s?/\s?month\b'), ' a month'),
];
