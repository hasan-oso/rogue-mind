/// Deterministic, serializable Xorshift64* PRNG.
class Rng {
  Rng(int seed) : _state = _init(seed);

  static int _init(int seed) {
    var s = seed & 0xFFFFFFFFFFFFFFFF;
    if (s == 0) s = 0x8A5CD789635D2DFF;
    return s;
  }

  int _state;

  int get state => _state;
  set state(int s) => _state = _init(s);

  /// Generates next 64-bit unsigned integer.
  int next64() {
    var x = _state;
    x ^= (x >> 12) & 0xFFFFFFFFFFFFFFFF;
    x ^= (x << 25) & 0xFFFFFFFFFFFFFFFF;
    x ^= (x >> 27) & 0xFFFFFFFFFFFFFFFF;
    _state = x & 0xFFFFFFFFFFFFFFFF;
    return (_state * 0x2545F4914F6CDD1D) & 0xFFFFFFFFFFFFFFFF;
  }

  /// Returns a double uniformly distributed in [0.0, 1.0).
  double nextDouble() {
    final v = (next64() >>> 11); // 53 bits of precision, unsigned
    return v / 9007199254740992.0;
  }

  /// Returns an integer uniformly distributed in [0, maxExclusive - 1].
  int nextInt(int maxExclusive) {
    if (maxExclusive <= 0) throw ArgumentError('maxExclusive must be > 0');
    return (nextDouble() * maxExclusive).floor();
  }

  /// Returns an integer uniformly distributed in [minInclusive, maxInclusive].
  int nextIntRange(int minInclusive, int maxInclusive) {
    if (maxInclusive < minInclusive) throw ArgumentError('maxInclusive must be >= minInclusive');
    return minInclusive + nextInt(maxInclusive - minInclusive + 1);
  }

  Map<String, dynamic> toJson() => {'state': _state.toString()};

  factory Rng.fromJson(Map<String, dynamic> json) {
    final s = int.parse(json['state'] as String);
    return Rng(s);
  }
}

