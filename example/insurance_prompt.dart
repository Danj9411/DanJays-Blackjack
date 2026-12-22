import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';

/// The UI only offers even money for a natural blackjack.
/// The engine remains responsible for enforcing legality.
List<InsuranceChoice> availableInsuranceChoices(BlackjackSession session, String playerId) {
  if (session.phase != SessionPhase.insuranceDecision ||
      session.currentRound?.pendingInsurancePlayers.contains(playerId) != true) {
    return const [];
  }
  final seats = session.currentRound!.round.seats.where((s) => s.seatId == playerId);
  if (seats.length != 1) return const [];
  return [
    InsuranceChoice.none,
    InsuranceChoice.insurance,
    if (seats.single.hands.first.isNatural) InsuranceChoice.evenMoney,
  ];
}

String insurancePrompt(List<InsuranceChoice> choices) =>
    'Insurance: ${choices.map((choice) => choice.name).join(' / ')}';

InsuranceChoice? parseInsuranceChoice(String input, List<InsuranceChoice> choices) {
  for (final choice in choices) {
    if (choice.name.toLowerCase() == input.toLowerCase().trim()) return choice;
  }
  return null;
}
