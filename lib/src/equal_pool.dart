import 'wager_ledger.dart';

/// Financial values are integer quarter-dollar units.
class PoolMember {
  final String id;
  final bool isHuman;
  int balanceUnits;
  final int joinOrder;

  PoolMember._(this.id, this.isHuman, this.balanceUnits, this.joinOrder);
}

class PoolLedger {
  final int minimumBetUnits;
  final List<PoolMember> _members = [];
  final List<PoolMember> _departedHumans = [];
  int _potUnits = 0;
  int _nextJoinOrder = 0;
  bool _closed = false;
  WagerLedger? _activeWagers;

  PoolLedger({required this.minimumBetUnits}) {
    if (minimumBetUnits <= 0) {
      throw ArgumentError.value(minimumBetUnits, 'minimumBetUnits');
    }
  }

  int get potUnits => _activeWagers?.potUnits ?? _potUnits;
  int get reserveUnits => minimumBetUnits * 2 * _members.length;
  List<PoolMember> get members => List.unmodifiable(_members);
  bool get isClosed => _closed;
  bool get isBetting => _activeWagers != null;
  bool get needsReplenishment => _members.isNotEmpty && potUnits < reserveUnits;

  /// Required equal payment in quarter-dollar units. Integer ceiling ensures
  /// every member pays identically and the final pot reaches the reserve.
  int get replenishmentPerMemberUnits {
    if (!needsReplenishment) return 0;
    final shortfall = reserveUnits - potUnits;
    return (shortfall + _members.length - 1) ~/ _members.length;
  }

  /// Transfer the same amount from every member to the pot, all or nothing.
  /// If any member cannot afford it, nobody is charged. Call only between hands.
  /// A member may instead color up via leave(), then retry with fewer members.
  int replenish() {
    _ensureIdle();
    if (_members.isEmpty) throw StateError('No players at table');
    final perMember = replenishmentPerMemberUnits;
    if (perMember == 0) return 0;
    if (_members.any((member) => member.balanceUnits < perMember)) {
      throw StateError('Member cannot afford equal pot replenishment');
    }
    for (final member in _members) {
      member.balanceUnits -= perMember;
    }
    _potUnits += perMember * _members.length;
    return perMember;
  }

  /// Explicitly add external funds to a member's bankroll between hands.
  /// This is not a color up; color up means leave() with a pot share.
  void addFunds(String id, int units) {
    _ensureIdle();
    if (units <= 0) throw ArgumentError.value(units, 'units');
    final matches = _members.where((member) => member.id == id);
    if (matches.length != 1) throw ArgumentError.value(id, 'id');
    matches.single.balanceUnits += units;
  }

  /// Start an escrow window. While open, the wager ledger owns balances and
  /// pool funds; membership, distribution and closing are locked.
  WagerLedger beginBetting() {
    _ensureIdle();
    if (_members.isEmpty) throw StateError('No players at table');
    if (needsReplenishment) {
      throw StateError('Replenish the shared pot reserve before betting');
    }
    final ledger = WagerLedger(
      balances: {for (final m in _members) m.id: m.balanceUnits},
      potUnits: _potUnits,
    );
    _activeWagers = ledger;
    return ledger;
  }

  /// Abort a failed betting-window initialization without copying uncommitted
  /// wager changes into the pool. Only the active ledger can be aborted.
  void abortBetting(WagerLedger ledger) {
    if (!identical(_activeWagers, ledger)) {
      throw StateError('Not the active betting window');
    }
    _activeWagers = null;
  }

  /// Atomically copy the fully settled wager window back to the pool.
  /// A window with outstanding escrow cannot be committed.
  void finishBetting(WagerLedger ledger) {
    if (!identical(_activeWagers, ledger)) {
      throw StateError('Not the active betting window');
    }
    if (ledger.escrow.isNotEmpty) {
      throw StateError('Outstanding wagers must be settled');
    }
    final balances = ledger.balances;
    if (balances.length != _members.length ||
        _members.any((m) => !balances.containsKey(m.id))) {
      throw StateError('Wager membership mismatch');
    }
    for (final member in _members) {
      member.balanceUnits = balances[member.id]!;
    }
    _potUnits = ledger.potUnits;
    _activeWagers = null;
  }

  int requiredBuyInUnits() => _members.isEmpty
      ? minimumBetUnits * 2
      : _potUnits ~/ _members.length;

  int join(String id, {required bool isHuman, required int balanceUnits}) {
    _ensureIdle();
    if (id.isEmpty || balanceUnits < 0 ||
        _members.any((m) => m.id == id) ||
        _departedHumans.any((m) => m.id == id)) {
      throw ArgumentError('Invalid or duplicate participant');
    }
    final buyIn = requiredBuyInUnits();
    if (balanceUnits < buyIn) {
      throw StateError('Insufficient funds for pool buy-in');
    }
    _members.add(PoolMember._(id, isHuman, balanceUnits - buyIn, _nextJoinOrder++));
    _potUnits += buyIn;
    return buyIn;
  }

  /// Call once per decision window for coalesced equal distributions.
  int distribute() {
    _ensureIdle();
    if (_members.isEmpty) return 0;
    final available = _potUnits - reserveUnits;
    if (available < _members.length) return 0;
    final perMember = available ~/ _members.length;
    for (final member in _members) {
      member.balanceUnits += perMember;
    }
    _potUnits -= perMember * _members.length;
    return perMember;
  }

  /// Color up: pay the departing member their equal share of the pot.
  int leave(String id) {
    _ensureIdle();
    final index = _members.indexWhere((m) => m.id == id);
    if (index < 0) throw ArgumentError.value(id, 'id');
    final share = _potUnits ~/ _members.length;
    final member = _members.removeAt(index);
    member.balanceUnits += share;
    _potUnits -= share;
    if (member.isHuman) _departedHumans.add(member);
    return share;
  }

  /// Final equal payout; residual quarters are Pity Money to the lowest
  /// bankroll human, ties broken by earliest human join order.
  String? close() {
    _ensureIdle();
    if (_members.isNotEmpty) {
      final share = _potUnits ~/ _members.length;
      for (final member in _members) {
        member.balanceUnits += share;
      }
      _potUnits -= share * _members.length;
    }
    final humans = [..._departedHumans, ..._members.where((m) => m.isHuman)];
    humans.sort((a, b) {
      final byBalance = a.balanceUnits.compareTo(b.balanceUnits);
      return byBalance != 0 ? byBalance : a.joinOrder.compareTo(b.joinOrder);
    });
    final recipient = humans.isEmpty ? null : humans.first;
    if (recipient != null) {
      recipient.balanceUnits += _potUnits;
      _potUnits = 0;
    }
    _closed = true;
    return recipient?.id;
  }

  void _ensureIdle() {
    if (_closed) throw StateError('Pool is closed');
    if (_activeWagers != null) {
      throw StateError('Finish outstanding wagers first');
    }
  }
}
