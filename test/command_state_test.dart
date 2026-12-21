import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/command_state.dart';

void main() {
  GameSnapshot fresh() => GameSnapshot(
        revision: 4,
        phase: TablePhase.playerTurns,
        activePlayerId: 'p1',
        legalMoves: {
          'p1': {PlayerMove.hit, PlayerMove.stand}
        },
      );

  test('accepts a legal current-turn command', () {
    final result = CommandGate.accept(
        fresh(),
        const PlayerCommand(
            playerId: 'p1', move: PlayerMove.hit, expectedRevision: 4));
    expect(result.state.revision, 5);
    expect(result.event.move, PlayerMove.hit);
  });
  test('rejects stale commands', () {
    expect(
        () => CommandGate.accept(
            fresh(),
            const PlayerCommand(
                playerId: 'p1', move: PlayerMove.hit, expectedRevision: 3)),
        throwsA(isA<CommandRejection>()));
  });
  test('rejects wrong player', () {
    expect(
        () => CommandGate.accept(
            fresh(),
            const PlayerCommand(
                playerId: 'p2', move: PlayerMove.hit, expectedRevision: 4)),
        throwsA(isA<CommandRejection>()));
  });
  test('rejects unavailable moves', () {
    expect(
        () => CommandGate.accept(
            fresh(),
            const PlayerCommand(
                playerId: 'p1', move: PlayerMove.split, expectedRevision: 4)),
        throwsA(isA<CommandRejection>()));
  });
  test('deeply freezes legal moves', () {
    final source = <PlayerMove>{PlayerMove.hit};
    final state = GameSnapshot(
        revision: 0,
        phase: TablePhase.playerTurns,
        activePlayerId: 'p1',
        legalMoves: {'p1': source});
    source.add(PlayerMove.split);
    expect(state.legalMoves['p1'], isNot(contains(PlayerMove.split)));
  });
}
