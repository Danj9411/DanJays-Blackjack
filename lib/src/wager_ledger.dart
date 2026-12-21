/// Pure quarter-dollar accounting for blackjack wagers.
/// This ledger is separate from PoolLedger membership. A future coordinator
/// must synchronize balances and the shared pot at betting-window boundaries;
/// the two ledgers must not simultaneously be live authorities.
enum WagerOutcome { blackjack, win, loss, push, surrender }

class WagerLedger {
  final Map<String, int> _balances;
  int _potUnits;
  final Map<String, int> _escrow = {};
  final Map<String, String> _owners = {};

  WagerLedger({required Map<String, int> balances, required int potUnits})
      : _balances = Map.of(balances),
        _potUnits = potUnits {
    if (potUnits < 0 ||
        balances.keys.any((id) => id.isEmpty) ||
        balances.values.any((value) => value < 0)) {
      throw ArgumentError('Invalid initial ledger balances');
    }
  }

  int get potUnits => _potUnits;
  Map<String, int> get balances => Map.unmodifiable(_balances);
  Map<String, int> get escrow => Map.unmodifiable(_escrow);
  int get totalUnits => _potUnits +
      _balances.values.fold<int>(0, (sum, value) => sum + value) +
      _escrow.values.fold<int>(0, (sum, value) => sum + value);

  /// One wager per globally unique hand key, e.g. 'player1:hand0'.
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

  /// Increase an existing wager for double-down; split hands use distinct keys.
  /// The caller must check gameplay eligibility before calling this method.
  void increase(String playerId, String handKey, int extraUnits) {
    _checkOwner(playerId, handKey);
    if (extraUnits <= 0) throw ArgumentError.value(extraUnits, 'extraUnits');
    if (_balances[playerId]! < extraUnits) {
      throw StateError('Insufficient bankroll');
    }
    _balances[playerId] = _balances[playerId]! - extraUnits;
    _escrow[handKey] = _escrow[handKey]! + extraUnits;
  }

  /// Returns stake plus winnings for wins, stake for pushes, and half stake
  /// for surrender. Fractional quarter-unit profits are rounded down.
  /// A settlement with insufficient shared-pot funds fails without mutation.
  int settle(String playerId, String handKey, WagerOutcome outcome) {
    _checkOwner(playerId, handKey);
    final stake = _escrow[handKey]!;
    final payout = switch (outcome) {
      WagerOutcome.blackjack => stake + (stake * 3 ~/ 2),
      WagerOutcome.win => stake * 2,
      WagerOutcome.loss => 0,
      WagerOutcome.push => stake,
      WagerOutcome.surrender => stake ~/ 2,
    };
    final potAfter = _potUnits + stake - payout;
    if (potAfter < 0) throw StateError('Insufficient pool funds for payout');
    _escrow.remove(handKey);
    _owners.remove(handKey);
    _potUnits = potAfter;
    _balances[playerId] = _balances[playerId]! + payout;
    return payout;
  }

  void _checkOwner(String playerId, String handKey) {
    if (!_balances.containsKey(playerId) || _owners[handKey] != playerId) {
      throw ArgumentError('Unknown wager or wrong player');
    }
  }
}
