import 'ai_profiles.dart';
import 'blackjack_session.dart';
import 'card.dart';
import 'hand.dart';
import 'insurance_settlement.dart';
import 'rules.dart';

/// A deterministic first-pass strategy, not a complete rules-specific
/// basic-strategy chart. Uses only the player's cards and dealer upcard.
class AiDecisionPolicy {
  const AiDecisionPolicy();

  PlayerAction choose(PlayerHand hand, PlayingCard dealerUpcard,
      Set<PlayerAction> allowed) {
    if (allowed.isEmpty) throw StateError('No legal actions for AI');
    final dealer = dealerUpcard.value;
    final total = hand.value.total;
    final soft = hand.value.isSoft;
    final pair = hand.cards.length == 2 &&
        hand.cards[0].value == hand.cards[1].value;
    final pairValue = pair ? hand.cards[0].value : 0;

    if (allowed.contains(PlayerAction.split) && pair) {
      if (pairValue == 11 || pairValue == 8 ||
          (pairValue == 9 && dealer != 7 && dealer < 10) ||
          (pairValue == 7 && dealer <= 7) ||
          (pairValue == 6 && dealer <= 6) ||
          (pairValue == 4 && dealer >= 5 && dealer <= 6) ||
          (pairValue == 3 && dealer <= 7) ||
          (pairValue == 2 && dealer <= 7)) {
        return PlayerAction.split;
      }
    }

    if (allowed.contains(PlayerAction.doubleDown)) {
      if (soft) {
        if ((total == 13 || total == 14) && dealer >= 5 && dealer <= 6 ||
            (total == 15 || total == 16) && dealer >= 4 && dealer <= 6 ||
            total == 17 && dealer >= 3 && dealer <= 6 ||
            total == 18 && dealer >= 3 && dealer <= 6) {
          return PlayerAction.doubleDown;
        }
      } else if (total == 11 || total == 10 && dealer <= 9 ||
          total == 9 && dealer >= 3 && dealer <= 6) {
        return PlayerAction.doubleDown;
      }
    }

    bool hit;
    if (soft) {
      hit = total <= 17 || total == 18 && dealer >= 9;
    } else {
      hit = total <= 11 || total == 12 && (dealer < 4 || dealer > 6) ||
          total >= 13 && total <= 16 && dealer >= 7;
    }
    if (hit && allowed.contains(PlayerAction.hit)) return PlayerAction.hit;
    if (allowed.contains(PlayerAction.stand)) return PlayerAction.stand;
    if (allowed.contains(PlayerAction.hit)) return PlayerAction.hit;
    return allowed.first;
  }
}

/// Operates an existing bot pool member through normal session commands.
/// Host creates the member with isHuman:false and manages its bankroll.
/// This controller never reads the dealer hole card or funds the shared pot.
class AiPlayerController {
  final BlackjackSession session;
  final String playerId;
  final AiDecisionPolicy policy;
  final AiBettingProfile bettingProfile;

  AiPlayerController(this.session, this.playerId,
      {this.policy = const AiDecisionPolicy(),
      AiBettingProfile? bettingProfile,
      bool playSideBet = false})
      : bettingProfile = bettingProfile ??
            AiBettingProfile(placeSideBet: playSideBet) {
    if (!session.pool.members.any((m) => m.id == playerId && !m.isHuman)) {
      throw ArgumentError.value(playerId, 'playerId', 'AI requires a bot member');
    }
  }

  /// Choose an affordable wager from the profile and mark ready.
  void betAndReady() {
    final minimum = session.pool.minimumBetUnits;
    final bankroll = session.pool.members
        .singleWhere((m) => m.id == playerId).balanceUnits;
    final main = bettingProfile.mainWager(minimum, bankroll);
    session.submitBet(playerId, main);
    final side = bettingProfile.sideWager(minimum, bankroll - main);
    if (side != null) session.submitSideBet(playerId, side);
    session.markReady(playerId);
  }

  /// Choose no insurance. Even money/insurance strategy can be added later.
  void declineInsurance() =>
      session.chooseInsurance(playerId, InsuranceChoice.none);

  /// Perform exactly one action if this bot has the active turn.
  /// Returns false if it is not this bot's turn.
  bool actIfTurn() {
    final funded = session.currentRound;
    if (funded == null || session.phase != SessionPhase.playerTurns) {
      return false;
    }
    final round = funded.round;
    if (round.activeSeat?.seatId != playerId) return false;
    final upcard = round.publicDealerCards.first;
    final action = policy.choose(round.activeHand!, upcard, round.allowedActions);
    session.act(playerId, action);
    return true;
  }
}
