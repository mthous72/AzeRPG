import 'dart:math';

/// Every kind of ID the client makes, in one place.

final _random = Random();

/// A random (version 4) UUID, such as a turn ID that lets a retry be matched
/// to the turn it repeats.
String newUuid([Random? random]) {
  final source = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => source.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// A short, unique request ID for a turn. Local providers use one as a new
/// turn's ID.
String newRequestId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
    '${_random.nextInt(1 << 32).toRadixString(36)}';

var _lastLocalId = 0;

/// The ID of a campaign or character kept only on this device: the time it
/// was made, in microseconds.
///
/// With no [at], the ID is also greater than every ID this app made before,
/// because some clocks (Windows') step in whole milliseconds, so two IDs
/// made in the same step would be equal and the second card or campaign
/// would overwrite the first. With [at], the ID is exactly that time.
String newLocalId([DateTime? at]) {
  if (at != null) return at.microsecondsSinceEpoch.toString();
  final now = DateTime.now().microsecondsSinceEpoch;
  _lastLocalId = now > _lastLocalId ? now : _lastLocalId + 1;
  return _lastLocalId.toString();
}
