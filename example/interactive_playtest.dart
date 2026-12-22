import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

// A standalone, local playtest. Does not modify the original console example.
// Money is represented internally as quarter-dollar units.
String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';

String prompt(String label) {
  stdout.write('$label > ');
  return stdin.readLineSync()?.trim().toLowerCase() ?? 'quit';
}

int? parseUnits(String input) {
  final amount = double.tryParse(input);
  if (amount == null || !amount.isFinite || amount <= 0) return null;
  final units = amount * 4;
  if (units != units.roundToDouble()) return null;
  return units.toInt();
}

String card(CardFace card) => '${card.rank.name} of ${card.suit.name}';

void show(BlackjackSession session) {
  final view = TableProjection.forPlayer(session, 'you');
  print('\n=== DanJay\'s Blackjack | Round ${view.roundNumber} ===');
  print('Phase: ${view.phase.name} | Pot: ${money(view.potUnits)} '
      '| Reserve: ${money(view.reserveUnits)}');
  print('Your bankroll: ${money(view.viewerBalanceUnits)}');
  if (view.viewerMainBetUnits != null) {
    print('Main bet: ${money(view.viewerMainBetUnits!)}');
  }
  if (view.viewerSideBetUnits != null) {
    print('Side bet: ${money(view.viewerSideBetUnits!)}');
  }
  if (view.dealerCards.isNotEmpty) {
    print('Dealer: ${view.dealerCards.map(card).join(', ')}'
        '${view.hiddenDealerCardCount > 0 ? ', [hidden]' : ''}');
  }
  for (final seat in view.seats) {
    for (final hand in seat.hands) {
      print('${seat.playerId} / ${hand.handId}: ${hand.cards.map(card).join(', ')}'
          '${hand.finished ? ' [finished]' : ''}');
    }
  }
  if (view.availableActions.isNotEmpty) {
    print('Available actions: ${view.availableActions.map((a) => a.name).join(', ')}');
  }
  if (view.phase == SessionPhase.settlementPending) {
    print('Pot top-up required: ${money(view.contributionPerMemberUnits)} per member.');
  }
}

void main() {
  print('DanJay\'s Blackjack: local interactive playtest');
  print('One human seat, randomized four-deck shoe, no network or real money.');
  print('Enter dollar amounts in increments of \$0.25. Type quit at any prompt.');
  final pool = PoolLedger(minimumBetUnits: 5); // $1.25 minimum.
  pool.join('you', isHuman: true, balanceUnits: 4000); // $1,000.
  final session = BlackjackSession(pool, Shoe(4));

  while (true) {
    try {
      if (session.phase == SessionPhase.idle) {
        if (pool.needsReplenishment) {
          print('Shared pot is below reserve.');
          final input = prompt('Type fund to replenish, or quit');
          if (input == 'quit') break;
          if (input == 'fund') print('Contributed ${money(pool.replenish())}.');
          continue;
        }
        session.openBetting(['you']);
      }
      show(session);
      switch (session.phase) {
        case SessionPhase.betting:
          final main = prompt('Main bet in dollars (e.g. 5)');
          if (main == 'quit') return;
          final mainUnits = parseUnits(main);
          if (mainUnits == null) {
            print('Enter a positive amount in \$0.25 increments.');
            continue;
          }
          session.submitBet('you', mainUnits);
          final side = prompt('Optional 3-card side bet in dollars (0 for none)');
          if (side == 'quit') return;
          if (side != '0') {
            final sideUnits = parseUnits(side);
            if (sideUnits == null) {
              print('Invalid side bet; returning to betting.');
              continue;
            }
            session.submitSideBet('you', sideUnits);
          } else if (session.submittedSideBets.containsKey('you')) {
            session.withdrawSideBet('you');
          }
          session.markReady('you');
        case SessionPhase.settlementPending:
          final input = prompt('Type fund to contribute equally and pay winnings');
          if (input == 'quit') return;
          if (input == 'fund') {
            print('Contributed ${money(session.fundPendingSettlement())}.');
          }
        case SessionPhase.insuranceDecision:
          final input = prompt('Insurance: none / insurance / evenMoney');
          if (input == 'quit') return;
          final choice = switch (input) {
            'none' => InsuranceChoice.none,
            'insurance' => InsuranceChoice.insurance,
            'evenmoney' => InsuranceChoice.evenMoney,
            _ => null,
          };
          if (choice == null) {
            print('Unknown insurance choice.');
          } else {
            session.chooseInsurance('you', choice);
          }
        case SessionPhase.playerTurns:
          final actions = TableProjection.forPlayer(session, 'you').availableActions;
          final input = prompt('Action (${actions.map((a) => a.name).join('/')})');
          if (input == 'quit') return;
          PlayerAction? selected;
          for (final action in actions) {
            if (action.name.toLowerCase() == input) selected = action;
          }
          if (selected == null) {
            print('Not an available action.');
          } else {
            session.act('you', selected);
          }
        case SessionPhase.roundSettled:
          final input = prompt('Round settled. Press Enter for next round, or quit');
          if (input == 'quit') return;
          session.completeRound();
        case SessionPhase.roundActive:
          print('Round is processing.');
          return;
        case SessionPhase.idle:
          break;
      }
    } on StateError catch (error) {
      print('Game rule: $error');
      if (session.phase == SessionPhase.settlementPending) {
        print('If funding is unaffordable, this playtest cannot add bankroll mid-round.');
      }
    } on ArgumentError catch (error) {
      print('Invalid input: $error');
    }
  }
  print('Thanks for playing!');
}
