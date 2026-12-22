/// Quarter-dollar accounting. All monetary values are integer units.
enum WagerOutcome {
  blackjack, win, loss, push, surrender,
  insuranceWin, insuranceLoss, evenMoney, sideBetWin,
}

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

  T transaction<T>(T Function() operation) {
    final balancesBefore = Map<String, int>.of(_balances);
    final escrowBefore = Map<String, int>.of(_escrow);
    final ownersBefore = Map<String, String>.of(_owners);
    final potBefore = _potUnits;
    try {
      return operation();
    } catch (_) {
      _balances..clear()..addAll(balancesBefore);
      _escrow..clear()..addAll(escrowBefore);
      _owners..clear()..addAll(ownersBefore);
      _potUnits = potBefore;
      rethrow;
    }
  }

  void addFunds(String playerId, int units) {
    if (!_balances.containsKey(playerId)) {
      throw ArgumentError.value(playerId, 'playerId');
    }
    if (units <= 0) throw ArgumentError.value(units, 'units');
    _balances[playerId] = _balances[playerId]! + units;
  }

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

  void increase(String playerId, String handKey, int extraUnits) {
    _checkOwner(playerId, handKey);
    if (extraUnits <= 0) throw ArgumentError.value(extraUnits, 'extraUnits');
    if (_balances[playerId]! < extraUnits) {
      throw StateError('Insufficient bankroll');
    }
    _balances[playerId] = _balances[playerId]! - extraUnits;
    _escrow[handKey] = _escrow[handKey]! + extraUnits;
  }

  int settle(String playerId, String handKey, WagerOutcome outcome) {
    _checkOwner(playerId, handKey);
    return settleBatch([WagerResult(playerId, handKey, outcome)])[handKey]!;
  }

  Map<String, int> _calculatePayouts(List<WagerResult> results,
      {bool allowPartial = false}) {
    if (results.isEmpty || (!allowPartial && results.length != _escrow.length)) {
      throw StateError('Settlement must include every outstanding wager');
    }
    final payouts = <String, int>{};
    for (final result in results) {
      _checkOwner(result.playerId, result.handKey);
      if (payouts.containsKey(result.handKey)) {
        throw ArgumentError('Duplicate settlement hand');
      }
      final stake = _escrow[result.handKey]!;
      payouts[result.handKey] = switch (result.outcome) {
        WagerOutcome.blackjack => stake + (stake * 3 ~/ 2),
        WagerOutcome.win || WagerOutcome.evenMoney => stake * 2,
        WagerOutcome.sideBetWin => stake * 10,
        WagerOutcome.insuranceWin => stake * 3,
        WagerOutcome.loss || WagerOutcome.insuranceLoss => 0,
        WagerOutcome.push => stake,
        WagerOutcome.surrender => stake ~/ 2,
      };
    }
    return payouts;
  }

  int _netPot(Map<String, int> payouts) {
    var net = _potUnits;
    for (final entry in payouts.entries) {
      net += _escrow[entry.key]! - entry.value;
    }
    return net;
  }

  void _checkReserve(int reserveUnits) {
    if (reserveUnits < 0) {
      throw ArgumentError.value(reserveUnits, 'reserveUnits');
    }
  }

  int requiredSettlementTopUpUnits(List<WagerResult> results,
      {int reserveUnits = 0, bool allowPartial = false}) {
    _checkReserve(reserveUnits);
    final net = _netPot(_calculatePayouts(results, allowPartial: allowPartial));
    return net < reserveUnits ? reserveUnits - net : 0;
  }

  int fundSettlementShortfallEqually(List<WagerResult> results,
      {int reserveUnits = 0, bool allowPartial = false}) {
    final shortfall = requiredSettlementTopUpUnits(results,
        reserveUnits: reserveUnits, allowPartial: allowPartial);
    if (shortfall == 0) return 0;
    if (_balances.isEmpty) throw StateError('No pool members to fund settlement');
    final each = (shortfall + _balances.length - 1) ~/ _balances.length;
    if (_balances.values.any((balance) => balance < each)) {
      throw StateError('Member cannot afford settlement contribution');
    }
    for (final id in _balances.keys) {
      _balances[id] = _balances[id]! - each;
    }
    _potUnits += each * _balances.length;
    return each;
  }

  int settleWithEqualFunding(List<WagerResult> results,
      {int reserveUnits = 0, bool allowPartial = false}) {
    _checkReserve(reserveUnits);
    final payouts = _calculatePayouts(results, allowPartial: allowPartial);
    final netBeforeFunding = _netPot(payouts);
    final shortfall = netBeforeFunding < reserveUnits
        ? reserveUnits - netBeforeFunding : 0;
    if (shortfall > 0 && _balances.isEmpty) {
      throw StateError('No pool members to fund settlement');
    }
    final each = shortfall == 0 ? 0 :
        (shortfall + _balances.length - 1) ~/ _balances.length;
    if (_balances.values.any((balance) => balance < each)) {
      throw StateError('Member cannot afford settlement contribution');
    }
    final updated = Map<String, int>.of(_balances);
    for (final id in updated.keys) {
      updated[id] = updated[id]! - each;
    }
    for (final result in results) {
      updated[result.playerId] = updated[result.playerId]! +
          payouts[result.handKey]!;
    }
    final finalPot = netBeforeFunding + each * _balances.length;
    if (finalPot < reserveUnits) throw StateError('Insufficient pool reserve');
    _balances..clear()..addAll(updated);
    _potUnits = finalPot;
    for (final result in results) {
      _escrow.remove(result.handKey);
      _owners.remove(result.handKey);
    }
    return each;
  }

  /// Commit an already approved, capacity-aware recovery plan and all payouts
  /// as one atomic settlement. No partial funding is retained on failure.
  /// The caller must authenticate approvals and resolve Forfeit & Leave before
  /// calling. Settlement still uses a zero floor by default.
  Map<String, int> settleWithPlannedFunding(
      List<WagerResult> results, Map<String, int> contributions,
      {int reserveUnits = 0, bool allowPartial = false}) {
    _checkReserve(reserveUnits);
    final payouts = _calculatePayouts(results, allowPartial: allowPartial);
    final netBeforeFunding = _netPot(payouts);
    final shortfall = netBeforeFunding < reserveUnits
        ? reserveUnits - netBeforeFunding : 0;
    var totalFunding = 0;
    for (final entry in contributions.entries) {
      if (!_balances.containsKey(entry.key) || entry.value < 0) {
        throw ArgumentError('Invalid settlement funding participant or amount');
      }
      if (_balances[entry.key]! < entry.value) {
        throw StateError('Settlement funding exceeds available bankroll');
      }
      totalFunding += entry.value;
    }
    if (totalFunding != shortfall) {
      throw StateError('Funding must exactly cover the settlement shortfall');
    }
    final updated = Map<String, int>.of(_balances);
    for (final entry in contributions.entries) {
      updated[entry.key] = updated[entry.key]! - entry.value;
    }
    for (final result in results) {
      updated[result.playerId] = updated[result.playerId]! +
          payouts[result.handKey]!;
    }
    final finalPot = netBeforeFunding + totalFunding;
    if (finalPot < reserveUnits) throw StateError('Insufficient pool reserve');
    // All checks and calculations above precede every mutation.
    _balances..clear()..addAll(updated);
    _potUnits = finalPot;
    for (final result in results) {
      _escrow.remove(result.handKey);
      _owners.remove(result.handKey);
    }
    return Map.unmodifiable(payouts);
  }

  Map<String, int> settleBatch(List<WagerResult> results,
      {int reserveUnits = 0, bool allowPartial = false}) {
    _checkReserve(reserveUnits);
    final payouts = _calculatePayouts(results, allowPartial: allowPartial);
    final netPot = _netPot(payouts);
    if (netPot < reserveUnits) {
      throw StateError('Insufficient pool funds or reserve for batch');
    }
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
