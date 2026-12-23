import 'dart:math';

import 'ai_player.dart';
import 'card.dart';
import 'hand.dart';
import 'rules.dart';

/// Original Python name families, excluding the Jun family by design.
const originalAiNames = <String>[
  'Darnel', 'Danix', 'D-Nova', 'Daziel', 'Nielix', 'Danoir', 'D-Byte',
  'Darnyx', 'D-Loom', 'Dantari',
  'Joolya', 'Julix', 'J-Lyn', 'Juwella', 'Junoa', 'J-Loop', 'Julara',
  'Juwi', 'J-Lux', 'Juleth',
  'Arakai', 'A-Rift', 'Aranox', 'Arakaii', 'A-Tek', 'Aralune', 'Arvyn',
  'A-Raider', 'Arith', 'Arakairos',
  'Sarn', 'S-Mo', 'Samuul', 'Slym', 'S4M', 'Sammich', 'S-Mint',
  'Sarnyx', 'SamuraiX', 'Smoove',
  'Gabelisk', 'G-Rail', 'Gabbro', 'G4B3', 'Gabrune', 'G-Bit', 'Gabbix',
  'G-Rogue', 'Gabrion', 'G-Muse',
  'Shelz', 'B-Shell', 'Sheltrix', 'Shibee', 'S-Loom', 'Sheluna', 'Shelbite',
  'S-Bop', 'Shelquinn', 'Shibella',
  'Kryz', 'K-Rune', 'Krystiq', 'Krysalis', 'K-Tal', 'Krystara', 'K-Rift',
  'Kryll', 'Krysynth', 'K-Myst',
];

enum AiPersonality { conservative, aggressive, balanced, chaos, basicHero, funGuy }

/// Personality calculations only propose wagers. They never change balances.
/// All amounts are integer quarter-dollar units and are checked again by the
/// session and wager ledger before any money moves.
class AiPersonalityBets {
  final AiPersonality personality;
  final Random random;
  AiPersonalityBets(this.personality, {Random? random})
      : random = random ?? Random();

  int mainWager(int minimum, int? maximum, int bankroll) {
    if (minimum <= 0 || bankroll < minimum ||
        (maximum != null && maximum < minimum)) {
      throw StateError('AI cannot afford the table minimum');
    }
    final cap = min(bankroll, maximum ?? bankroll);
    final desired = switch (personality) {
      AiPersonality.conservative || AiPersonality.basicHero => minimum,
      AiPersonality.balanced => minimum + (cap - minimum) ~/ 2,
      AiPersonality.funGuy => _randomBetween(minimum, max(minimum, cap ~/ 2)),
      AiPersonality.aggressive => min(cap, bankroll * 3 ~/ 5),
      AiPersonality.chaos => _randomBetween(minimum, cap),
    };
    return max(minimum, min(desired, cap));
  }

  int _randomBetween(int low, int high) => low + random.nextInt(high - low + 1);

  int? sideWager(int minimum, int? maximum, int bankrollRemaining) {
    if (minimum <= 0 || bankrollRemaining < minimum ||
        (maximum != null && maximum < minimum)) {
      return null;
    }
    final cap = min(bankrollRemaining, maximum ?? bankrollRemaining);
    final probability = switch (personality) {
      AiPersonality.conservative || AiPersonality.basicHero => 0.0,
      AiPersonality.aggressive => 0.5,
      AiPersonality.balanced || AiPersonality.funGuy =>
        bankrollRemaining > 400 ? 0.7 : 0.2,
      AiPersonality.chaos => 0.5,
    };
    if (random.nextDouble() >= probability) {
      return null;
    }
    return switch (personality) {
      AiPersonality.aggressive => cap,
      AiPersonality.chaos => _randomBetween(minimum, cap),
      _ => minimum,
    };
  }
}

/// Uses the existing legal-action set as the final authority. Personalities
/// cannot force an unaffordable double, split, or any forbidden action.
class PersonalityAiDecisionPolicy extends AiDecisionPolicy {
  final AiPersonality personality;
  const PersonalityAiDecisionPolicy(this.personality);

  @override
  PlayerAction choose(PlayerHand hand, PlayingCard dealerUpcard,
      Set<PlayerAction> allowed) {
    if (allowed.isEmpty) {
      throw StateError('No legal actions for AI');
    }
    final total = hand.value.total;
    if (total >= 21 && allowed.contains(PlayerAction.stand)) {
      return PlayerAction.stand;
    }
    if (personality == AiPersonality.basicHero ||
        personality == AiPersonality.chaos ||
        personality == AiPersonality.funGuy) {
      return super.choose(hand, dealerUpcard, allowed);
    }
    final standAt = switch (personality) {
      AiPersonality.conservative => 12,
      AiPersonality.aggressive => 15,
      AiPersonality.balanced => 16,
      _ => 17,
    };
    final preferred = total >= standAt ? PlayerAction.stand : PlayerAction.hit;
    if (allowed.contains(preferred)) {
      return preferred;
    }
    return super.choose(hand, dealerUpcard, allowed);
  }
}
