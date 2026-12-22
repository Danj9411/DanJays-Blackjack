import 'config.dart';
import 'equal_pool.dart';
import 'funded_round.dart';
import 'round.dart';
import 'shoe.dart';

/// Between-round coordinator. Player actions and insurance remain on
/// [FundedRound]; this class never bypasses its financial safeguards.
class BlackjackSession {
  final PoolLedger pool;
  final Shoe shoe;
  final RulesConfig config;
  FundedRound? _current;
  int _completedRounds = 0;

  BlackjackSession(this.pool, this.shoe, {this.config = const RulesConfig()}) {
    config.validate();
    if (shoe.configuredDecks != null && shoe.configuredDecks != config.decks) {
      throw ArgumentError('Shoe deck count does not match rules configuration');
    }
  }

  FundedRound? get currentRound => _current;
  int get completedRounds => _completedRounds;

  /// Open and start one funded round. A failed start leaves this session idle;
  /// FundedRound is responsible for rolling back its own startup changes.
  FundedRound startRound(List<RoundSeat> seats, Map<String, int> stakes) {
    if (_current != null) {
      throw StateError('Complete the current round before starting another');
    }
    final round = BlackjackRound(shoe, seats, config: config);
    final funded = FundedRound(pool, round, stakes);
    funded.start();
    _current = funded;
    return funded;
  }

  /// Close a fully settled round, return cards to the shoe, and optionally
  /// reshuffle at the round boundary. Never release a pending settlement.
  void completeRound() {
    final funded = _current;
    if (funded == null || !funded.isSettled ||
        funded.round.phase != RoundPhase.finished) {
      throw StateError('Round must finish financial settlement first');
    }
    final reshuffle = funded.round.shouldReshuffleAtBoundary();
    funded.round.collectDiscards();
    if (reshuffle) shoe.reshuffleAtBoundary();
    _current = null;
    _completedRounds++;
  }
}
