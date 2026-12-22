import 'dart:io';

import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'round_results_builder.dart';

// Standalone local playtest. The original console prototype remains unchanged.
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

void show(BlackjackSession session, Map<String, String> names) {
  final view = TableProjection.forPlayer(session, 'you');
  print('\n=== DanJay\'s Blackjack | Round ${view.roundNumber} ===');
  print('Phase: ${view.phase.name} | Pot: ${money(view.potUnits)} '
      '| Reserve: ${money(view.reserveUnits)}');
  print('Your bankroll: ${money(view.viewerBalanceUnits)}');
  for (final member in session.pool.members) {
    if (member.id != 'you') {
      print('${names[member.id]} bankroll: '
          '${money(session.currentRound?.wagers.balances[member.id] ?? member.balanceUnits)}');
    }
  }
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
      print('${names[seat.playerId] ?? seat.playerId} / ${hand.handId}: '
          '${hand.cards.map(card).join(', ')}'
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
  print('Four-deck shoe, simulated dollars, no network.');
  print('Enter dollar amounts in increments of \$0.25. Type quit to exit.');
  final input = prompt('How many AI opponents? (0-6)');
  if (input == 'quit') return;
  final botCount = int.tryParse(input);
  if (botCount == null || botCount < 0 || botCount > 6) {
    print('Please restart and enter a number from 0 to 6.');
    return;
  }

  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('you', isHuman: true, balanceUnits: 4000);
  final names = <String, String>{'you': 'You'};
  final namePool = AiNamePool([
    'Ace', 'Blaze', 'Charlie', 'Dee', 'Frankie', 'Jules',
    'Morgan', 'Pip', 'Quinn', 'Riley', 'Sam', 'Tess',
  ]);
  final ids = <String>['you'];
  for (var i = 1; i <= botCount; i++) {
    final id = 'bot$i';
    pool.join(id, isHuman: false, balanceUnits: 4000);
    ids.add(id);
    names[id] = namePool.next('Bot $i');
  }
  final session = BlackjackSession(pool, Shoe(4));
  final bots = <String, AiPlayerController>{
    for (var i = 1; i <= botCount; i++)
      'bot$i': AiPlayerController(session, 'bot$i',
          bettingProfile: AiBettingProfile(mainBetMultiplier: i)),
  };
  print('Seats: ${ids.map((id) => names[id]).join(', ')}');

  // Capture balances at the opening of each betting window, before escrow.
  final startingBalances = <String, int>{};
  final contributions = <String, int>{};
  var displayedRound = -1;
  void captureBalances() {
    startingBalances
      ..clear()
      ..addEntries(pool.members.map((m) => MapEntry(m.id, m.balanceUnits)));
    contributions
      ..clear()
      ..addEntries(ids.map((id) => MapEntry(id, 0)));
  }
  void recordContribution(int each) {
    if (each <= 0) return;
    for (final id in ids) {
      contributions[id] = (contributions[id] ?? 0) + each;
    }
  }

  while (true) {
    try {
      if (session.phase == SessionPhase.idle) {
        if (pool.needsReplenishment) {
          print('Shared pot is below reserve.');
          final choice = prompt('Type fund to replenish, or quit');
          if (choice == 'quit') return;
          if (choice == 'fund') print('Each contributed ${money(pool.replenish())}.');
          continue;
        }
        captureBalances();
        session.openBetting(ids);
      }

      // Bot decisions are processed synchronously by the local host.
      if (session.phase == SessionPhase.insuranceDecision) {
        final pending = session.currentRound!.pendingInsurancePlayers;
        final botPending = pending.where(bots.containsKey).toList();
        if (botPending.isNotEmpty) {
          for (final id in botPending) {
            bots[id]!.declineInsurance();
            print('${names[id]} declined insurance.');
          }
          continue;
        }
      }
      if (session.phase == SessionPhase.playerTurns) {
        final active = session.currentRound!.round.activeSeat?.seatId;
        final bot = bots[active];
        if (bot != null) {
          final hand = session.currentRound!.round.activeHand!;
          final action = bot.policy.choose(hand,
              session.currentRound!.round.publicDealerCards.first,
              session.currentRound!.round.allowedActions);
          bot.actIfTurn();
          print('${names[active]} chose ${action.name}.');
          continue;
        }
      }

      if (session.phase == SessionPhase.roundSettled &&
          displayedRound != session.completedRounds + 1) {
        print(formatRoundResults(session, names, startingBalances, contributions));
        displayedRound = session.completedRounds + 1;
      } else {
        show(session, names);
      }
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
          for (final bot in bots.values) {
            bot.betAndReady();
          }
          session.markReady('you');
        case SessionPhase.settlementPending:
          final choice = prompt('Type fund for equal contributions from everyone');
          if (choice == 'quit') return;
          if (choice == 'fund') {
            final each = session.fundPendingSettlement();
            recordContribution(each);
            print('Each contributed ${money(each)}.');
          }
        case SessionPhase.insuranceDecision:
          final choice = prompt('Insurance: none / insurance / evenMoney');
          if (choice == 'quit') return;
          final selected = switch (choice) {
            'none' => InsuranceChoice.none,
            'insurance' => InsuranceChoice.insurance,
            'evenmoney' => InsuranceChoice.evenMoney,
            _ => null,
          };
          if (selected == null) {
            print('Unknown insurance choice.');
          } else {
            session.chooseInsurance('you', selected);
          }
        case SessionPhase.playerTurns:
          final actions = TableProjection.forPlayer(session, 'you').availableActions;
          final choice = prompt('Action (${actions.map((a) => a.name).join('/')})');
          if (choice == 'quit') return;
          PlayerAction? selected;
          for (final action in actions) {
            if (action.name.toLowerCase() == choice) selected = action;
          }
          if (selected == null) {
            print('Not an available action.');
          } else {
            session.act('you', selected);
          }
        case SessionPhase.roundSettled:
          final choice = prompt('Round settled. Press Enter for next round, or quit');
          if (choice == 'quit') return;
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
        print('An unaffordable contribution requires restarting this playtest.');
      }
    } on ArgumentError catch (error) {
      print('Invalid input: $error');
    }
  }
}
