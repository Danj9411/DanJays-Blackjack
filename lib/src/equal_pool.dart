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
  /// Optional host-selected initial contribution per member. Existing core
  /// callers retain the original two-minimum default when this is omitted.
  final int? initialBuyInUnits;
  final List<PoolMember> _members = [];
  final List<PoolMember> _departedHumans = [];
  final Map<String, PoolMember> _inactiveHumans = {};
  final Set<String> _forfeitedHumanIds = {};
  int _potUnits = 0;
  int _nextJoinOrder = 0;
  bool _closed = false;
  WagerLedger? _activeWagers;

  PoolLedger({required this.minimumBetUnits, this.initialBuyInUnits}) {
    if (minimumBetUnits <= 0 ||
        (initialBuyInUnits != null && initialBuyInUnits! < minimumBetUnits)) {
      throw ArgumentError('Initial buy-in must be at least the minimum bet');
    }
  }

  int get potUnits => _activeWagers?.potUnits ?? _potUnits;
  int get reserveUnits => minimumBetUnits * 2 * _members.length;
  List<PoolMember> get members => List.unmodifiable(_members);
  Map<String, int> get inactiveHumanBalances => Map.unmodifiable(
      {for (final entry in _inactiveHumans.entries) entry.key: entry.value.balanceUnits});
  Set<String> get forfeitedHumanIds => Set.unmodifiable(_forfeitedHumanIds);
  bool get isClosed => _closed;
  bool get isBetting => _activeWagers != null;
  bool get needsReplenishment => _members.isNotEmpty && potUnits < reserveUnits;

  int get replenishmentPerMemberUnits {
    if (!needsReplenishment) return 0;
    final shortfall = reserveUnits - potUnits;
    return (shortfall + _members.length - 1) ~/ _members.length;
  }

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

  void addFunds(String id, int units) {
    _ensureIdle();
    if (units <= 0) throw ArgumentError.value(units, 'units');
    final matches = _members.where((member) => member.id == id);
    if (matches.length != 1) throw ArgumentError.value(id, 'id');
    matches.single.balanceUnits += units;
  }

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

  void abortBetting(WagerLedger ledger) {
    if (!identical(_activeWagers, ledger)) {
      throw StateError('Not the active betting window');
    }
    _activeWagers = null;
  }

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
      ? (initialBuyInUnits ?? minimumBetUnits * 2)
      : _potUnits ~/ _members.length;

  int join(String id, {required bool isHuman, required int balanceUnits}) {
    _ensureIdle();
    if (id.isEmpty || balanceUnits < 0 ||
        _members.any((m) => m.id == id) ||
        _departedHumans.any((m) => m.id == id) ||
        _inactiveHumans.containsKey(id)) {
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

  /// Only call after all wagers settle. An expired disconnect receives their
  /// pot share; Forfeit & Leave transfers remaining bankroll into the pot.
  int deactivateAfterSettlement(String id, {required bool forfeitAndLeave}) {
    _ensureIdle();
    final index = _members.indexWhere((m) => m.id == id);
    if (index < 0 || !_members[index].isHuman) {
      throw ArgumentError.value(id, 'id');
    }
    final member = _members.removeAt(index);
    if (forfeitAndLeave) {
      _potUnits += member.balanceUnits;
      member.balanceUnits = 0;
      _forfeitedHumanIds.add(id);
      _inactiveHumans[id] = member;
      return 0;
    }
    final share = _potUnits ~/ (_members.length + 1);
    member.balanceUnits += share;
    _potUnits -= share;
    _inactiveHumans[id] = member;
    return share;
  }

  int rejoinInactive(String id) {
    _ensureIdle();
    final member = _inactiveHumans[id];
    if (member == null) throw ArgumentError.value(id, 'id');
    final buyIn = requiredBuyInUnits();
    if (member.balanceUnits < buyIn) {
      throw StateError('Insufficient saved bankroll for returning buy-in');
    }
    _inactiveHumans.remove(id);
    member.balanceUnits -= buyIn;
    _members.add(member);
    _potUnits += buyIn;
    _forfeitedHumanIds.remove(id);
    return buyIn;
  }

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

  /// Ordinary Color Up, not settlement forfeiture.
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

  /// The final residual goes only to a human who did not forfeit.
  /// If none is eligible, leave the game open and the funds untouched so the
  /// host can record an unresolved balance rather than refund a forfeiture.
  String? close() {
    _ensureIdle();
    final humans = [
      ..._departedHumans,
      ..._inactiveHumans.values.where((m) => !_forfeitedHumanIds.contains(m.id)),
      ..._members.where((m) => m.isHuman),
    ];
    if (humans.isEmpty && _potUnits > 0 && _members.isEmpty) {
      throw StateError('Unclaimed pot: no eligible human recipient');
    }
    if (_members.isNotEmpty) {
      final share = _potUnits ~/ _members.length;
      for (final member in _members) {
        member.balanceUnits += share;
      }
      _potUnits -= share * _members.length;
    }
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
