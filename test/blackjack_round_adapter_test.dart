import 'package:test/test.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:danjays_blackjack_core/src/command_state.dart';
import 'package:danjays_blackjack_core/src/command_executor.dart';
import 'package:danjays_blackjack_core/src/blackjack_round_adapter.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

void main() {
  test('stand through command pipeline finishes real round', () {
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine),
      c(3, Rank.seven), c(4, Rank.eight),
    ]), [RoundSeat('p1')]);
    round.start();
    final executor = CommandExecutor(round: BlackjackRoundAdapter(round));
    expect(executor.state.activePlayerId, 'p1');
    expect(executor.state.legalMoves['p1'], contains(PlayerMove.stand));
    final result = executor.execute(const PlayerCommand(
      playerId: 'p1', move: PlayerMove.stand, expectedRevision: 0));
    expect(round.phase, RoundPhase.finished);
    expect(result.state.phase, TablePhase.finished);
    expect(result.state.revision, 1);
  });

  test('wrong player cannot mutate the round', () {
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.ten), c(2, Rank.nine),
      c(3, Rank.seven), c(4, Rank.eight),
    ]), [RoundSeat('p1')]);
    round.start();
    final executor = CommandExecutor(round: BlackjackRoundAdapter(round));
    final before = round.activeHand!.cards.length;
    expect(() => executor.execute(const PlayerCommand(
      playerId: 'intruder', move: PlayerMove.hit, expectedRevision: 0)),
      throwsA(isA<CommandRejection>()));
    expect(round.activeHand!.cards.length, before);
    expect(executor.state.revision, 0);
  });

  test('split through pipeline creates two real hands', () {
    final round = BlackjackRound(Shoe.ordered([
      c(1, Rank.eight), c(2, Rank.five),
      c(3, Rank.eight), c(4, Rank.nine),
      c(5, Rank.three), c(6, Rank.four),
    ]), [RoundSeat('p1', additionalStakeUnits: 1)]);
    round.start();
    final executor = CommandExecutor(round: BlackjackRoundAdapter(round));
    expect(executor.state.legalMoves['p1'], contains(PlayerMove.split));
    executor.execute(const PlayerCommand(
      playerId: 'p1', move: PlayerMove.split, expectedRevision: 0));
    expect(round.seats.first.hands.length, 2);
    expect(round.seats.first.additionalStakeUnits, 0);
    expect(executor.state.revision, 1);
  });
}
