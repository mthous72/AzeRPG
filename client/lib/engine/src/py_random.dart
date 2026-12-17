/// Python's `random.Random`, as far as the engine uses it.
///
/// A narrative check with a seed must roll the same dice on the device as
/// on the backend, so this is the same Mersenne Twister, seeded the way
/// CPython seeds it from an integer. All arithmetic stays within 32 bits,
/// so it gives the same numbers when compiled to JavaScript.
library;

import 'dart:math';

const _n = 624;
const _m = 397;
const _mask = 0xffffffff;

/// `(a * b) mod 2^32` without leaving the range JavaScript holds exactly.
int _multiply(int a, int b) {
  final low = (a & 0xffff) * b;
  final high = ((a >>> 16) * (b & 0xffff)) & 0xffff;
  return (low + high * 0x10000) & _mask;
}

/// `(a + b) mod 2^32` for 32-bit operands.
int _add(int a, int b) => (a + b) & _mask;

class PyRandom {
  /// As `random.Random(seed)`. A null [seed] draws one from the platform's
  /// secure source, as Python does.
  factory PyRandom([int? seed]) =>
      PyRandom.big(seed == null ? _randomSeed() : BigInt.from(seed));

  /// As `random.Random(seed)` for a seed of any size.
  PyRandom.big(BigInt seed) {
    var rest = seed.abs();
    final key = <int>[];
    final word = BigInt.from(_mask);
    while (rest > BigInt.zero) {
      key.add((rest & word).toInt());
      rest >>= 32;
    }
    if (key.isEmpty) key.add(0);
    _seedFromKey(key);
  }

  final _state = List<int>.filled(_n, 0);
  var _index = _n;

  static BigInt _randomSeed() {
    final source = Random.secure();
    var seed = BigInt.zero;
    for (var i = 0; i < 4; i++) {
      seed =
          (seed << 32) |
          BigInt.from(
            source.nextInt(0x10000) * 0x10000 + source.nextInt(0x10000),
          );
    }
    return seed;
  }

  void _seedFromKey(List<int> key) {
    final mt = _state;
    mt[0] = 19650218;
    for (var i = 1; i < _n; i++) {
      final previous = mt[i - 1];
      mt[i] = _add(_multiply(previous ^ (previous >>> 30), 1812433253), i);
    }
    var i = 1;
    var j = 0;
    for (var k = max(_n, key.length); k > 0; k--) {
      final previous = mt[i - 1];
      final mixed = mt[i] ^ _multiply(previous ^ (previous >>> 30), 1664525);
      mt[i] = _add(_add(mixed & _mask, key[j]), j);
      i++;
      j++;
      if (i >= _n) {
        mt[0] = mt[_n - 1];
        i = 1;
      }
      if (j >= key.length) j = 0;
    }
    for (var k = _n - 1; k > 0; k--) {
      final previous = mt[i - 1];
      final mixed = mt[i] ^ _multiply(previous ^ (previous >>> 30), 1566083941);
      // Subtract i, modulo 2^32.
      mt[i] = _add(mixed & _mask, 0x100000000 - i);
      i++;
      if (i >= _n) {
        mt[0] = mt[_n - 1];
        i = 1;
      }
    }
    mt[0] = 0x80000000;
    _index = _n;
  }

  void _twist() {
    final mt = _state;
    for (var k = 0; k < _n; k++) {
      final y = (mt[k] & 0x80000000) | (mt[(k + 1) % _n] & 0x7fffffff);
      var next = mt[(k + _m) % _n] ^ (y >>> 1);
      if (y & 1 == 1) next ^= 0x9908b0df;
      mt[k] = next & _mask;
    }
    _index = 0;
  }

  /// The next 32 random bits.
  int nextUint32() {
    if (_index >= _n) _twist();
    var y = _state[_index++];
    y ^= y >>> 11;
    y = (y ^ ((y << 7) & 0x9d2c5680)) & _mask;
    y = (y ^ ((y << 15) & 0xefc60000)) & _mask;
    y ^= y >>> 18;
    return y & _mask;
  }

  /// Python's `randint(low, high)`: a whole number from [low] to [high],
  /// both included. The range may hold at most 2^32 numbers.
  int randint(int low, int high) {
    final width = high - low + 1;
    if (width < 1) throw ArgumentError('empty range for randint');
    if (width > _mask) throw ArgumentError('range too wide for randint');
    // Python asks for as many bits as `width` has, and draws again until
    // the number is below it.
    final shift = 32 - width.bitLength;
    var value = nextUint32() >>> shift;
    while (value >= width) {
      value = nextUint32() >>> shift;
    }
    return low + value;
  }
}
