import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';
import '../example/insurance_prompt.dart';

PlayingCard c(int id, Rank rank) => PlayingCard(id, rank, Suit.hearts);

BlackjackSession insuranceSession(Rank first, Rank second) {
  final pool = PoolLedger(minimumBetUnits: 5);
  pool.join('you', isHuman: true, balanceUnits: 200);
  final session = BlackjackSession(pool, Shoe.ordered([
    c(1, first), c(2, Rank.ace), c(3, second), c(4, Rank.nine),
  ]));
  session.startRound([RoundSeat('you')], {'you': 5});
  return session;
}

void main() {
  test('19 against dealer Ace does not offer even money', () {
    final session = insuranceSession(Rank.nine, Rank.ten);
    expect(session.phase, SessionPhase.insuranceDecision);
    final choices = availableInsuranceChoices(session, 'you');
    expect(choices, [InsuranceChoice.none, InsuranceChoice.insurance]);
    expect(insurancePrompt(choices), 'Insurance: none / insurance');
    expect(parseInsuranceChoice('evenmoney', choices), isNull);
  });

  test('natural blackjack against dealer Ace offers even money', () {
    final session = insuranceSession(Rank.ace, Rank.ten);
    final choices = availableInsuranceChoices(session, 'you');
    expect(choices, contains(InsuranceChoice.evenMoney));
    expect(parseInsuranceChoice('evenmoney', choices), InsuranceChoice.evenMoney);
  });
}
