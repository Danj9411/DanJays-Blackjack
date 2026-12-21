/// Financial values are stored as integer quarter-dollar units.
/// This module handles pool membership and distributions, not blackjack bets.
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

  PoolLedger({required this.minimumBetUnits}) {
    if (minimumBetUnits <= 0) {
      throw ArgumentError.value(minimumBetUnits, 'minimumBetUnits');
    }
  }

  int get potUnits => _potUnits;
  int get reserveUnits => minimumBetUnits * 2 * _members.length;
  List<PoolMember> get members => List.unmodifiable(_members);
  bool get isClosed => _closed;

  /// All existing members have one equal claim on the current pot.
  /// The first member seeds the initial two-minimum-bet reserve.
  int requiredBuyInUnits() => _members.isEmpty
      ? minimumBetUnits * 2
      : _potUnits ~/ _members.length;

  int join(String id, {required bool isHuman, required int balanceUnits}) {
    _ensureOpen();
    if (id.isEmpty || balanceUnits < 0 ||
        _members.any((m) => m.id == id) ||
        _departedHumans.any((m) => m.id == id)) {
      throw ArgumentError('Invalid or duplicate participant');
    }
    final buyIn = requiredBuyInUnits();
    if (balanceUnits < buyIn) throw StateError('Insufficient funds for pool buy-in');
    _members.add(PoolMember._(id, isHuman, balanceUnits - buyIn, _nextJoinOrder++));
    _potUnits += buyIn;
    return buyIn;
  }

  /// Pool distribution requests in the same decision window should invoke
  /// this method once. The largest equal payout preserves the reserve.
  int distribute() {
    _ensureOpen();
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

  /// Departures occur only between hands. The member receives one equal
  /// share, rounded down to a quarter; any remainder stays in the pool.
  int leave(String id) {
    _ensureOpen();
    final index = _members.indexWhere((m) => m.id == id);
    if (index < 0) throw ArgumentError.value(id, 'id');
    final share = _potUnits ~/ _members.length;
    final member = _members.removeAt(index);
    member.balanceUnits += share;
    _potUnits -= share;
    if (member.isHuman) _departedHumans.add(member);
    return share;
  }

  /// Final settlement: all active members receive equal quarter-unit shares.
  /// Any leftover units go to the human with the lowest final bankroll;
  /// ties are resolved by earliest join order, including departed humans.
  /// Returns the pity recipient ID, or null when no human is eligible.
  String? close() {
    _ensureOpen();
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

  void _ensureOpen() {
    if (_closed) throw StateError('Pool is closed');
  }
}
