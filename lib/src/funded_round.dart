import 'equal_pool.dart';
import 'round.dart';
import 'round_settlement.dart';
import 'rules.dart';
import 'wager_ledger.dart';

/// Coordinates one round's wagers and gameplay. Call start once, then act.
/// This is an initial synchronous coordinator, not a full transaction rollback
/// mechanism for unexpected engine failures after card draws.
class FundedRound {
  final PoolLedger pool;
  final BlackjackRound round;
  final Map<String, int> stakes;
  WagerLedger? _wagers;
  bool _settled = false;

  FundedRound(this.pool, this.round, Map<String, int> stakes)
      : stakes = Map.unmodifiable(stakes);

  WagerLedger get wagers {
    final value = _wagers;
    if (value == null) throw StateError('Round not started');
    return value;
  }

  bool get isSettled => _settled;

  void start() {
    if (_wagers != null || round.phase != RoundPhase.notStarted) {
      throw StateError('Round already started');
    }
    final ids = round.seats.map((s) => s.seatId).toSet();
    if (stakes.length != ids.length || !stakes.keys.toSet().containsAll(ids) ||
        stakes.values.any((v) => v <= 0)) {
      throw ArgumentError('Exactly one positive initial stake per seat required');
    }
    // Reject an insufficient initial deal before opening financial escrow.
    round.shoe.ensureAvailable(2 * (round.seats.length + 1));
    for (final seat in round.seats) {
      final member = pool.members.where((m) => m.id == seat.seatId);
      if (member.length != 1 || member.single.balanceUnits < stakes[seat.seatId]!) {
        throw StateError('Unfunded player stake');
      }
    }
    final ledger = pool.beginBetting();
    for (final seat in round.seats) {
      ledger.place(seat.seatId, seat.hands.first.id, stakes[seat.seatId]!);
    }
    _wagers = ledger;
    round.start();
    _settleIfFinished();
  }

  void act(String playerId, PlayerAction action) {
    if (_settled || _wagers == null || round.activeSeat?.seatId != playerId ||
        !round.allowedActions.contains(action)) {
      throw StateError('Illegal or unfunded action');
    }
    final seat = round.activeSeat!;
    final hand = round.activeHand!;
    final handId = hand.id;
    final stake = stakes[playerId]!;
    if (action == PlayerAction.doubleDown || action == PlayerAction.split) {
      if (wagers.balances[playerId]! < stake) {
        throw StateError('Insufficient bankroll for additional wager');
      }
      round.shoe.ensureAvailable(action == PlayerAction.split ? 2 : 1);
    }
    final previousHandIds = seat.hands.map((h) => h.id).toSet();
    round.act(playerId, action);
    if (action == PlayerAction.doubleDown) {
      wagers.increase(playerId, handId, stake);
    } else if (action == PlayerAction.split) {
      final added = seat.hands.where((h) => !previousHandIds.contains(h.id)).toList();
      if (added.length != 1) throw StateError('Unexpected split hand count');
      wagers.place(playerId, added.single.id, stake);
    }
    _settleIfFinished();
  }

  void _settleIfFinished() {
    if (_settled || round.phase != RoundPhase.finished) return;
    RoundSettlement.settleRound(round, wagers);
    pool.finishBetting(wagers);
    _settled = true;
  }
}
