import 'card.dart';

/// A side-bet rule is pure: it does not mutate cards, hands or financial state.
/// Additional side bets can implement this interface without changing the
/// Blackjack rules engine.
abstract class SideBetRule {
  String get id;
  int get profitMultiplier;
  bool wins(List<PlayingCard> playerOpeningCards, PlayingCard dealerUpcard);

  /// Returns stake plus winnings on a win, otherwise zero. Financial values
  /// are integer quarter-dollar units, as in WagerLedger.
  int payoutUnits(int stakeUnits, List<PlayingCard> playerOpeningCards,
      PlayingCard dealerUpcard) {
    if (stakeUnits <= 0) throw ArgumentError.value(stakeUnits, 'stakeUnits');
    return wins(playerOpeningCards, dealerUpcard)
        ? stakeUnits * (profitMultiplier + 1)
        : 0;
  }
}

/// Original DanJay's Blackjack side bet: two opening player cards plus the
/// dealer's public upcard form a flush, three of a kind, or three-card straight.
/// Each qualifying combination pays 9:1 profit, with the stake returned.
class ThreeCardCombinationSideBet extends SideBetRule {
  @override
  String get id => 'threeCardCombination';

  @override
  int get profitMultiplier => 9;

  @override
  bool wins(List<PlayingCard> playerOpeningCards, PlayingCard dealerUpcard) {
    if (playerOpeningCards.length != 2) {
      throw ArgumentError.value(playerOpeningCards.length,
          'playerOpeningCards.length', 'Exactly two opening cards required');
    }
    final cards = [...playerOpeningCards, dealerUpcard];
    if (cards.map((c) => c.id).toSet().length != 3) {
      throw ArgumentError('Side-bet cards must be physically distinct');
    }
    if (cards.every((c) => c.suit == cards.first.suit)) return true;
    if (cards.every((c) => c.rank == cards.first.rank)) return true;

    final ranks = cards.map((c) => c.rank.index + 2).toSet();
    if (ranks.length != 3) return false;
    final sorted = ranks.toList()..sort();
    if (sorted[1] == sorted[0] + 1 && sorted[2] == sorted[1] + 1) {
      return true;
    }
    // Ace can be low (A-2-3) or high (Q-K-A), but never wraps K-A-2.
    return ranks.containsAll({14, 2, 3});
  }
}

/// The initial release registers only the original three-card combination.
/// Future rules can be added here without changing the evaluator contract.
class SideBetCatalog {
  final Map<String, SideBetRule> _rules;

  SideBetCatalog(Iterable<SideBetRule> rules)
      : _rules = {for (final rule in rules) rule.id: rule} {
    if (_rules.isEmpty || _rules.length != rules.length) {
      throw ArgumentError('Side-bet IDs must be unique and nonempty');
    }
    if (_rules.keys.any((id) => id.isEmpty) ||
        _rules.values.any((rule) => rule.profitMultiplier < 0)) {
      throw ArgumentError('Invalid side-bet definition');
    }
  }

  factory SideBetCatalog.firstRelease() =>
      SideBetCatalog([ThreeCardCombinationSideBet()]);

  Set<String> get ids => Set.unmodifiable(_rules.keys.toSet());

  SideBetRule rule(String id) {
    final result = _rules[id];
    if (result == null) throw ArgumentError.value(id, 'id', 'Unknown side bet');
    return result;
  }
}
