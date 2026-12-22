import 'dart:math';

/// Host-issued, single-use invitation codes for an existing seat.
/// Codes must be delivered privately by the host, never listed to clients.
/// This is an initial LAN admission mechanism, not account authentication.
class LanInvites {
  final Map<String, String> _pending = {};
  final Random _random = Random.secure();

  String issue(String playerId) {
    if (playerId.isEmpty) {
      throw ArgumentError.value(playerId, 'playerId');
    }
    final bytes = List<int>.generate(24, (_) => _random.nextInt(256));
    final token = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    _pending[token] = playerId;
    return token;
  }

  /// Returns the host-bound player ID exactly once; null means invalid/reused.
  String? redeem(String token) => _pending.remove(token);

  void revoke(String token) {
    _pending.remove(token);
  }
}
