import 'package:test/test.dart';
import 'package:danjays_blackjack_core/src/command_executor.dart';
import 'package:danjays_blackjack_core/src/command_state.dart';
import 'package:danjays_blackjack_core/src/host_command_gateway.dart';

class _Round implements RoundActionPort {
  int applied = 0;
  bool fail = false;
  @override
  TablePhase phase = TablePhase.playerTurns;
  @override
  String? activePlayerId = 'alice';
  @override
  Map<String, Set<PlayerMove>> legalMoves = {
    'alice': {PlayerMove.hit, PlayerMove.stand},
  };
  @override
  void apply(String playerId, PlayerMove move) {
    if (fail) throw StateError('Rejected by engine');
    applied++;
    if (move == PlayerMove.stand) {
      phase = TablePhase.dealerTurn;
      activePlayerId = null;
      legalMoves = {};
    }
  }
}

void main() {
  test('accepted command and identical replay apply only once', () {
    final round = _Round();
    final gateway = HostCommandGateway(CommandExecutor(round: round));
    final seat = HostSeatBinding('alice');
    const request = HostMoveRequest(
        commandId: 'cmd-1', expectedRevision: 0, move: PlayerMove.stand);
    final first = gateway.submit(seat, request);
    final replay = gateway.submit(seat, request);
    expect(identical(first, replay), isTrue);
    expect(first.revision, 1);
    expect(round.applied, 1);
  });

  test('command ID reuse with altered payload is rejected', () {
    final round = _Round();
    final gateway = HostCommandGateway(CommandExecutor(round: round));
    final seat = HostSeatBinding('alice');
    gateway.submit(seat, const HostMoveRequest(
        commandId: 'x', expectedRevision: 0, move: PlayerMove.hit));
    expect(() => gateway.submit(seat, const HostMoveRequest(
        commandId: 'x', expectedRevision: 1, move: PlayerMove.hit)),
        throwsA(isA<CommandRejection>()));
    expect(round.applied, 1);
  });

  test('wrong seat and stale revision cannot reach engine', () {
    final round = _Round();
    final gateway = HostCommandGateway(CommandExecutor(round: round));
    expect(() => gateway.submit(HostSeatBinding('bob'), const HostMoveRequest(
        commandId: 'b', expectedRevision: 0, move: PlayerMove.hit)),
        throwsA(isA<CommandRejection>()));
    expect(() => gateway.submit(HostSeatBinding('alice'), const HostMoveRequest(
        commandId: 'a', expectedRevision: 7, move: PlayerMove.hit)),
        throwsA(isA<CommandRejection>()));
    expect(round.applied, 0);
  });

  test('failed engine action is not cached or acknowledged', () {
    final round = _Round()..fail = true;
    final gateway = HostCommandGateway(CommandExecutor(round: round));
    final seat = HostSeatBinding('alice');
    const request = HostMoveRequest(
        commandId: 'retry', expectedRevision: 0, move: PlayerMove.hit);
    expect(() => gateway.submit(seat, request), throwsStateError);
    expect(gateway.executor.state.revision, 0);
    round.fail = false;
    expect(gateway.submit(seat, request).revision, 1);
    expect(round.applied, 1);
  });

  test('fresh ID cannot bypass stale revision after accepted move', () {
    final round = _Round();
    final gateway = HostCommandGateway(CommandExecutor(round: round));
    final seat = HostSeatBinding('alice');
    gateway.submit(seat, const HostMoveRequest(
        commandId: 'one', expectedRevision: 0, move: PlayerMove.hit));
    expect(() => gateway.submit(seat, const HostMoveRequest(
        commandId: 'two', expectedRevision: 0, move: PlayerMove.hit)),
        throwsA(isA<CommandRejection>()));
    expect(round.applied, 1);
  });
}
