import 'package:danjays_blackjack_app/local/local_game_session.dart';
import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local setup opens betting for human and AI without placing wagers', () {
    final game = LocalGameSession.create();
    final view = game.playerView;
    expect(game.session.pool.members.length, 2);
    expect(view.phase, SessionPhase.betting);
    expect(view.bettingPlayers, [LocalGameSession.playerId, LocalGameSession.aiId]);
    expect(view.viewerMainBetUnits, isNull);
    expect(game.session.submittedBets, isEmpty);
    expect(view.potUnits, 50);
    expect(view.viewerBalanceUnits, 3975);
    expect(game.minimumBetUnits, 5);
    expect(game.maximumBetUnits, 25);
    expect(game.smallestChipUnits, 1);
    expect(game.affordableBetUnits, 3975);
    expect(game.activeHumanHandId, isNull);
  });

  test('debug table cash includes seated balances and the shared pot', () {
    final game = LocalGameSession.create();
    final pool = game.session.pool;
    final expected = pool.potUnits + pool.members.fold<int>(
      0, (total, member) => total + member.balanceUnits);
    expect(game.debugTableCashUnits, expected);
    expect(game.debugTableCashUnits, 8000);

    pool.addFunds(LocalGameSession.playerId, 4);
    expect(game.debugTableCashUnits, expected + 4);
  });

  test('debug table cash uses the active ledger total during a round', () {
    final game = LocalGameSession.create();
    final before = game.debugTableCashUnits;
    game.betAndDeal(5);
    final wagers = game.session.currentRound!.wagers;
    expect(game.debugTableCashUnits, wagers.totalUnits);
    expect(wagers.totalUnits, before);
  });

  test('invalid bet cannot deal cards or move money', () {
    final game = LocalGameSession.create();
    expect(() => game.betAndDeal(0), throwsArgumentError);
    expect(() => game.betAndDeal(3991), throwsArgumentError);
    expect(() => game.betAndDeal(26), throwsArgumentError);
    expect(game.playerView.phase, SessionPhase.betting);
    expect(game.playerView.potUnits, 50);
    expect(game.playerView.dealerCards, isEmpty);
    expect(game.session.submittedBets, isEmpty);
  });

  test('human and AI wagers start a real backend round', () {
    final game = LocalGameSession.create();
    game.betAndDeal(5);
    final view = game.playerView;
    expect(game.session.currentRound, isNotNull);
    expect(view.phase, isNot(SessionPhase.betting));
    expect(view.seats.length, 2);
    expect(view.dealerCards, isNotEmpty);
    expect(view.seats.singleWhere((seat) => seat.playerId == LocalGameSession.playerId)
        .hands.first.cards, isNotEmpty);
    expect(game.canLeave, isFalse);
    if (view.availableActions.isNotEmpty) {
      expect(game.activeHumanHandId, isNotNull);
    }
  });

  test('canceling unsubmitted betting leaves balances unchanged', () {
    final game = LocalGameSession.create();
    game.cancelUnfundedBetting();
    expect(game.session.phase, SessionPhase.idle);
    expect(game.session.pool.potUnits, 50);
    expect(game.session.pool.members.first.balanceUnits, 3975);
  });
}
