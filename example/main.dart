import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

void main() {
  final round = BlackjackRound(Shoe(4), [
    RoundSeat('Player', additionalStakeUnits: 1),
    RoundSeat('Bot', additionalStakeUnits: 1),
  ]);
  round.start();
  while (round.phase == RoundPhase.playerTurns) {
    final seat = round.activeSeat!;
    final actions = round.allowedActions;
    final action = actions.contains(PlayerAction.stand) ? PlayerAction.stand : actions.first;
    round.act(seat.seatId, action);
  }
  print(round.outcomes());
}
