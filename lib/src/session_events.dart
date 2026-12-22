/// Trusted, in-memory event history. Not a redacted multiplayer projection.
enum SessionEventType {
  bettingOpened, betSubmitted, betWithdrawn, playerReady, playerUnready,
  bettingCancelled, bettingExpired, roundStarted, insuranceRequired,
  insuranceChosen, playerActionAccepted, settlementPending,
  settlementCompleted, roundClosed,
  sideBetSubmitted, sideBetWithdrawn, sideBetSettlementPending,
  sideBetSettlementCompleted,
}

/// Immutable event with a strictly increasing session-local sequence.
/// Amounts are integer quarter-dollar units, not currency decimals.
class SessionEvent {
  final int sequence;
  final SessionEventType type;
  final String? playerId;
  final int? amountUnits;
  final int roundNumber;

  const SessionEvent(this.sequence, this.type, this.roundNumber,
      {this.playerId, this.amountUnits});
}
