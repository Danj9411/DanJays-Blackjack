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

  /// Start an escrow window. While open, the wager ledger owns balances and
  /// pool funds; membership, distribution and closing are locked.
  WagerLedger beginBetting() {
    _ensureIdle();
    if (_members.isEmpty) throw StateError('No players at table');
    final ledger = WagerLedger(
      balances: {for (final m in _members) m.id: m.balanceUnits},
      potUnits: _potUnits,
    );
    _activeWagers = ledger;
    return ledger;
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
