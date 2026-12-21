import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/command_state.dart';
import 'package:danjays_blackjack_core/src/command_executor.dart';

class FakeRound implements RoundActionPort {
  bool fail = false;
  int applied = 0;
  @override
  TablePhase phase = TablePhase.playerTurns;
  @override
  String? activePlayerId = 'p1';
  @override
  Map<String, Set<PlayerMove>> legalMoves = {
    'p1': {PlayerMove.hit, PlayerMove.stand},
  };

  @override
  void apply(String playerId, PlayerMove move) {
    if (fail) throw StateError('Engine rejected action');
    applied++;
    if (move == PlayerMove.stand) {
      phase = TablePhase.dealerTurn;
      activePlayerId = null;
      legalMoves = {};
    }
  }
}

void main() {
  test('accepted move is applied and published exactly once', () {
    final round = FakeRound();
    final executor = CommandExecutor(round: round);
    final result = executor.execute(const PlayerCommand(
        playerId: 'p1', move: PlayerMove.hit, expectedRevision: 0));
    expect(round.applied, 1);
    expect(result.state.revision, 1);
    expect(executor.state.revision, 1);
  });

  test('stale move never reaches the engine', () {
    final round = FakeRound();
    final executor = CommandExecutor(round: round);
    expect(
        () => executor.execute(const PlayerCommand(
            playerId: 'p1', move: PlayerMove.hit, expectedRevision: 3)),
        throwsA(isA<CommandRejection>()));
    expect(round.applied, 0);
    expect(executor.state.revision, 0);
  });

  test('engine rejection does not publish a new revision', () {
    final round = FakeRound()..fail = true;
    final executor = CommandExecutor(round: round);
    expect(
        () => executor.execute(const PlayerCommand(
            playerId: 'p1', move: PlayerMove.hit, expectedRevision: 0)),
        throwsStateError);
    expect(executor.state.revision, 0);
  });

  test('new phase and legal moves come from the round engine', () {
    final round = FakeRound();
    final executor = CommandExecutor(round: round);
    final result = executor.execute(const PlayerCommand(
        playerId: 'p1', move: PlayerMove.stand, expectedRevision: 0));
    expect(result.state.phase, TablePhase.dealerTurn);
    expect(result.state.activePlayerId, isNull);
    expect(result.state.legalMoves, isEmpty);
  });
}
