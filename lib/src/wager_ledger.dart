/// Quarter-dollar accounting. All monetary values are integer units.
enum WagerOutcome { blackjack, win, loss, push, surrender }

/// One result for a uniquely identified, escrowed hand.
class WagerResult {
  final String playerId;
  final String handKey;
  final WagerOutcome outcome;
  const WagerResult(this.playerId, this.handKey, this.outcome);
}

class WagerLedger {
  final Map<String, int> _balances;
  int _potUnits;
  final Map<String, int> _escrow = {};
  final Map<String, String> _owners = {};

  WagerLedger({required Map<String, int> balances, required int potUnits})
      : _balances = Map.of(balances), _potUnits = potUnits {
    if (potUnits < 0 || balances.keys.any((id) => id.isEmpty) ||
        balances.values.any((value) => value < 0)) {
      throw ArgumentError('Invalid initial ledger balances');
    }
  }

  int get potUnits => _potUnits;
  Map<String, int> get balances => Map.unmodifiable(_balances);
  Map<String, int> get escrow => Map.unmodifiable(_escrow);
  int get totalUnits => _potUnits +
      _balances.values.fold<int>(0, (sum, v) => sum + v) +
      _escrow.values.fold<int>(0, (sum, v) => sum + v);

  void place(String playerId, String handKey, int stakeUnits) {
    if (!_balances.containsKey(playerId) || handKey.isEmpty ||
        stakeUnits <= 0 || _escrow.containsKey(handKey)) {
      throw ArgumentError('Invalid wager');
    }
    if (_balances[playerId]! < stakeUnits) {
      throw StateError('Insufficient bankroll');
    }
    _balances[playerId] = _balances[playerId]! - stakeUnits;
    _escrow[handKey] = stakeUnits;
    _owners[handKey] = playerId;
  }

  /// For double-down. Splits require a distinct wager for each new hand.
  void increase(String playerId, String handKey, int extraUnits) {
    _checkOwner(playerId, handKey);
    if (extraUnits <= 0) throw ArgumentError.value(extraUnits, 'extraUnits');
    if (_balances[playerId]! < extraUnits) {
      throw StateError('Insufficient bankroll');
    }
    _balances[playerId] = _balances[playerId]! - extraUnits;
    _escrow[handKey] = _escrow[handKey]! + extraUnits;
  }

  /// A repeated/unknown single-hand settlement is an invalid argument,
  /// even when the escrow is now empty. Preserve that public API contract.
  int settle(String playerId, String handKey, WagerOutcome outcome) {
    _checkOwner(playerId, handKey);
    return settleBatch([WagerResult(playerId, handKey, outcome)])[handKey]!;
  }

  /// Validate every hand and the combined net pot change BEFORE mutating.
  /// Netting losses against wins permits a table to settle as one transaction.
  /// All escrowed hands must be included; partial batches are rejected.
  Map<String, int> settleBatch(List<WagerResult> results) {
    if (results.isEmpty || results.length != _escrow.length) {
      throw StateError('Settlement must include every outstanding wager');
    }
    final payouts = <String, int>{};
    var netPot = _potUnits;
    for (final result in results) {
      _checkOwner(result.playerId, result.handKey);
      if (payouts.containsKey(result.handKey)) {
        throw ArgumentError('Duplicate settlement hand');
      }
      final stake = _escrow[result.handKey]!;
      final payout = switch (result.outcome) {
        WagerOutcome.blackjack => stake + (stake * 3 ~/ 2),
        WagerOutcome.win => stake * 2,
        WagerOutcome.loss => 0,
        WagerOutcome.push => stake,
        WagerOutcome.surrender => stake ~/ 2,
      };
      payouts[result.handKey] = payout;
      netPot += stake - payout;
    }
    if (netPot < 0) throw StateError('Insufficient pool funds for batch');
    // All checks complete. No fallible operations remain in the commit phase.
    for (final result in results) {
      _balances[result.playerId] = _balances[result.playerId]! +
          payouts[result.handKey]!;
      _escrow.remove(result.handKey);
      _owners.remove(result.handKey);
    }
    _potUnits = netPot;
    return Map.unmodifiable(payouts);
  }

  void _checkOwner(String playerId, String handKey) {
    if (!_balances.containsKey(playerId) || _owners[handKey] != playerId) {
      throw ArgumentError('Unknown wager or wrong player');
    }
  }
}
