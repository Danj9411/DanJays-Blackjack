import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'round_results.dart';

/// Read-only presentation adapter. Call only after all settlements succeed.
List<PlayerRoundResults> buildRoundResults(
    BlackjackSession session, Map<String, String> names,
    Map<String, int> startingBalances, Map<String, int> contributions) {
  if (session.phase != SessionPhase.roundSettled) {
    throw StateError('Round is not settled');
  }
  final funded = session.currentRound!;
  final round = funded.round;
  final balances = funded.wagers.balances;
  final outcomes = round.outcomes();
  final reports = <PlayerRoundResults>[];
  for (final seat in round.seats) {
    final id = seat.seatId;
    final lines = <ResultLine>[];
    for (var i = 0; i < seat.hands.length; i++) {
      final hand = seat.hands[i];
      final stake = funded.stakes[id]! * (hand.doubled ? 2 : 1);
      final evenMoney = funded.insuranceChoices[id] == InsuranceChoice.evenMoney && i == 0;
      final handOutcome = outcomes[id]![i];
      final outcome = evenMoney ? 'EVEN MONEY'
          : handOutcome == HandOutcome.loss && hand.isBust ? 'LOSS (BUST)'
          : handOutcome.name.toUpperCase();
      final returned = evenMoney ? stake * 2 : switch (handOutcome) {
        HandOutcome.blackjack => stake + (stake * 3 ~/ 2),
        HandOutcome.win => stake * 2,
        HandOutcome.push => stake,
        HandOutcome.surrender => stake ~/ 2,
        HandOutcome.loss => 0,
      };
      final label = 'Hand ${i + 1}${hand.isSplitHand ? ' (split)' : ''}${hand.doubled ? ' (doubled)' : ''} '
          '[${hand.cards.map((c) => '${c.rank.name} of ${c.suit.name}').join(', ')}; total ${hand.value.total}]';
      lines.add(ResultLine(label, outcome, stake, returned));
    }
    final side = funded.sideStakes[id];
    if (side != null) {
      final won = funded.sideBetWins[id] == true;
      lines.add(ResultLine('Three-card side bet', won ? 'WIN' : 'LOSS', side, won ? side * 10 : 0));
    }
    if (funded.insuranceChoices[id] == InsuranceChoice.insurance) {
      final stake = funded.stakes[id]! ~/ 2;
      lines.add(ResultLine('Insurance', round.dealerNatural ? 'WIN' : 'LOSS',
          stake, round.dealerNatural ? stake * 3 : 0));
    }
    final start = startingBalances[id];
    final end = balances[id];
    if (start == null || end == null) throw StateError('Missing bankroll for $id');
    reports.add(PlayerRoundResults(
      playerName: names[id] ?? id,
      startingBalanceUnits: start,
      endingBalanceUnits: end,
      poolContributionsUnits: contributions[id] ?? 0,
      lines: lines,
    ));
  }
  return List.unmodifiable(reports);
}

String formatRoundResults(BlackjackSession session, Map<String, String> names,
    Map<String, int> startingBalances, Map<String, int> contributions) {
  final round = session.currentRound!.round;
  final dealer = round.dealerCards;
  final reports = buildRoundResults(session, names, startingBalances, contributions);
  final endingPot = session.currentRound!.wagers.potUnits;
  final wagerNet = reports.fold<int>(0, (sum, r) => sum + r.wagerNetUnits);
  final totalContributions = reports.fold<int>(0, (sum, r) => sum + r.poolContributionsUnits);
  // Reconstruct the pot at betting open from settled wagers and funding.
  final startingPot = endingPot + wagerNet - totalContributions;
  if (startingPot < 0 || reports.any((r) => r.unexplainedUnits != 0)) {
    throw StateError('Round results do not reconcile');
  }
  String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';
  final losses = reports.expand((r) => r.lines)
      .where((line) => line.netUnits < 0)
      .fold<int>(0, (sum, line) => sum - line.netUnits);
  final winnings = reports.expand((r) => r.lines)
      .where((line) => line.netUnits > 0)
      .fold<int>(0, (sum, line) => sum + line.netUnits);
  final header = 'ROUND ${session.completedRounds + 1} RESULTS\n'
      'DEALER: ${dealer.map((c) => '${c.rank.name} of ${c.suit.name}').join(', ')} '
      '(total ${evaluateHand(dealer).total})\n';
  final potSummary = '\nSHARED POT SUMMARY\n'
      'Starting pot: ${money(startingPot)}\n'
      'Player net losses: ${money(losses)}\n'
      'Player net winnings: ${money(winnings)}\n'
      'Settlement contributions: ${money(totalContributions)}\n'
      'Ending pot: ${money(endingPot)}\n'
      'Required reserve: ${money(session.pool.reserveUnits)}\n';
  return header + reports.map((r) => r.format()).join('\n') + potSummary;
}
