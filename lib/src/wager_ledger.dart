/// Pure quarter-dollar accounting for blackjack wagers.
///
/// This ledger is intentionally separate from PoolLedger membership. A future
/// session coordinator will transfer the current balances and pool pot into
/// this ledger at the start of a betting window, then apply its final balances
/// back after all wagers settle. Never run both ledgers as live authorities.
enum WagerOutcome { blackjack, win, loss, push, surrender }

class WagerLedger {
  final Map<String, int> _balances;
  int _potUnits;
  final Map<String, int> _escrow = {};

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

  /// One wager per unique hand key, e.g. 'player1:hand0'.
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
  }

  /// Add an extra stake for a split or double before dealing its cards.
  /// The caller must check game-rule eligibility first.
  void increase(String playerId, String handKey, int extraUnits) {
    if (!_balances.containsKey(playerId) || !_escrow.containsKey(handKey) ||
        extraUnits <= 0) {
      throw ArgumentError('Invalid wager increase');
    }
    if (_balances[playerId]! < extraUnits) {
      throw StateError('Insufficient bankroll');
    }
    _balances[playerId] = _balances[playerId]! - extraUnits;
    _escrow[handKey] = _escrow[handKey]! + extraUnits;
  }

  /// Settlement returns stake plus winnings for wins, and returns stake for
  /// pushes. Natural blackjack pays 3:2 profit, rounded down to one unit.
  /// Surrender returns half the stake, rounded down to one unit.
  /// Payouts come from the shared pot; insufficient funds reject atomically.
  int settle(String playerId, String handKey, WagerOutcome outcome) {
    if (!_balances.containsKey(playerId) || !_escrow.containsKey(handKey)) {
      throw ArgumentError('Unknown wager');
    }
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
    _potUnits = potAfter;
    _balances[playerId] = _balances[playerId]! + payout;
    return payout;
  }
}
