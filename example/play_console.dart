import 'dart:io';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

String cards(Iterable<PlayingCard> cards) => cards.map((c) => c.toString()).join(', ');
String dollars(int units) => '\$${(units / 4).toStringAsFixed(2)}';

void main() {
  final pool = PoolLedger(minimumBetUnits: 20); // $5 minimum.
  pool.join('you', isHuman: true, balanceUnits: 400);
  pool.join('bot-reserve', isHuman: false, balanceUnits: 400);
  final shoe = Shoe(2);
  stdout.writeln('DanJay\'s Blackjack - console preview');
  stdout.writeln('Fixed \$5 wager. The second funded member is a pool contributor, not an active seat.');
  while (true) {
    final player = pool.members.firstWhere((m) => m.id == 'you');
    stdout.writeln('\nYour bankroll: ${dollars(player.balanceUnits)} | Pot: ${dollars(pool.potUnits)}');
    if (player.balanceUnits < 20) {
      stdout.writeln('Not enough bankroll for another \$5 hand.');
      break;
    }
    stdout.write('Play a hand? [y/n]: ');
    if (stdin.readLineSync()?.trim().toLowerCase() != 'y') break;
    final round = BlackjackRound(shoe, [RoundSeat('you', additionalStakeUnits: 3)],
        config: const RulesConfig(decks: 2));
    final funded = FundedRound(pool, round, {'you': 20});
    try {
      funded.start();
      while (!funded.isSettled) {
        stdout.writeln('\nDealer: ${cards(round.publicDealerCards)}');
        for (final hand in round.seats.single.hands) {
          stdout.writeln('${hand.id}: ${cards(hand.cards)} (total ${hand.value.total})');
        }
        if (funded.isInsuranceDecision) {
          final canTakeEvenMoney = round.seats.single.hands.first.isNatural;
          stdout.write(canTakeEvenMoney
              ? 'Insurance [i], even money [e], decline [n]: '
              : 'Insurance [i], decline [n]: ');
          final input = stdin.readLineSync()?.trim().toLowerCase();
          final choice = switch (input) {
            'i' => InsuranceChoice.insurance,
            'e' when canTakeEvenMoney => InsuranceChoice.evenMoney,
            'n' => InsuranceChoice.none,
            _ => null,
          };
          if (choice == null) {
            stdout.writeln('Choose one of the displayed options.');
            continue;
          }
          try {
            funded.chooseInsurance('you', choice);
          } on StateError catch (error) {
            stdout.writeln(error);
          }
          continue;
        }
        final legal = round.allowedActions;
        if (round.phase != RoundPhase.playerTurns) break;
        stdout.writeln('Current hand: ${round.activeHand!.id}');
        stdout.writeln('Legal: ${legal.map((a) => a.name).join(', ')}');
        stdout.write('Action [h=hit, s=stand, d=double, p=split, r=surrender]: ');
        final input = stdin.readLineSync()?.trim().toLowerCase();
        final action = switch (input) {
          'h' => PlayerAction.hit,
          's' => PlayerAction.stand,
          'd' => PlayerAction.doubleDown,
          'p' => PlayerAction.split,
          'r' => PlayerAction.surrender,
          _ => null,
        };
        if (action == null || !legal.contains(action)) {
          stdout.writeln('Choose one of the legal actions.');
          continue;
        }
        try {
          funded.act('you', action);
        } on StateError catch (error) {
          stdout.writeln(error);
        }
      }
      stdout.writeln('Dealer final: ${cards(round.dealerCards)}');
      stdout.writeln('Results: ${round.outcomes()['you']!.map((o) => o.name).join(', ')}');
      stdout.writeln('Bankroll: ${dollars(pool.members.firstWhere((m) => m.id == 'you').balanceUnits)}');
      round.collectDiscards();
      if (round.shouldReshuffleAtBoundary()) shoe.reshuffleAtBoundary();
    } on StateError catch (error) {
      stdout.writeln('Round halted: $error');
      break;
    }
  }
  if (!pool.isBetting) {
    pool.close();
    stdout.writeln('Session closed.');
  }
}
