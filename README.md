# DanJay's Blackjack

Pure Dart Blackjack engine and shared-pool economy. **Core gameplay and financial transaction safeguards are implemented and locally tested; this is not yet a finished playable app.** No Flutter UI or networking is included.

**Design reference:** Technical Architecture Specification v1.3. This README describes the repository's current implementation rather than claiming all planned milestones are complete.

## Implemented

- Physical card identities, configurable multi-deck shoe, discard-only automatic recycling and round-boundary reshuffles.
- Two-pass dealing, dealer hole-card visibility, dealer hit rules, hand scoring, natural blackjack, Hit / Stand / Double Down / Split / Surrender.
- Configurable rules and deterministic test shoes.
- Shared pool, bankrolls, wagers, escrow, insurance/even money, settlement, equal replenishment and shortfall funding, Color Up and Pity Money.
- Transactional shoe, dealer draw, round/gameplay and financial ledger rollback. Funded actions and insurance decisions coordinate game and wager rollback; failed funded-round startup releases the betting window.
- Independent command/state gate and executor scaffolding (not yet a complete network-facing session protocol).
- **Session lifecycle:** `BlackjackSession` manages one funded round at a time, returns discards and applies boundary reshuffles, and allows subsequent rounds.
- **Betting and readiness:** `openBetting(playerIds, timeout: ...)`, `submitBet(playerId, units)`, `markReady(playerId)`, `unready(playerId)` and `cancelBetting()`. Bets are proposals until everyone is ready; the final ready action attempts to start a funded round through the existing protected ledger. If startup fails, the window remains open and the last ready flag is undone.
- **Optional betting deadline:** `expireBetting()` processes an expired window without charging anyone or auto-readying players. The host must poll it when idle; player bet/ready actions also reject an expired window. `SessionPhase` is a read-only lifecycle projection, not an event journal.
- Dart regression tests for gameplay, card identity, economy, settlement, rollback, lifecycle, betting readiness and deadlines.

## Run locally

With Dart SDK installed, from the repository root:

```bash
dart pub get
dart analyze
dart test
dart run example/main.dart
```

The example is an engine demonstration, not a complete console game. The console prototype has not been changed. Tests are run locally by the project owner; the GitHub connector does not execute Dart.

## Architecture boundaries

- `BlackjackRound` owns cards, hands, visibility and rules. `RoundSeat.additionalStakeUnits` is an abstract action allowance, not a bankroll.
- `FundedRound` coordinates rules with `WagerLedger` and `PoolLedger` for real financial decisions.
- `BlackjackSession` coordinates **between-round lifecycle and pre-round readiness** only. It does not accept unauthenticated remote commands. `completeRound()` is allowed only after a funded round is fully settled, not while settlement contributions remain pending.
- `submitBet` does not debit funds; `FundedRound.start()` validates and commits initial stakes once all participants are ready. A ready player must unready before changing their proposed bet.
- Public `BlackjackRound` objects expose the hole card to trusted engine code. Never send them directly to remote clients; a future projection layer must redact hidden information.

## Next work

1. Explicit transition events and readiness/timeout policy refinements; side-bet decision windows and dealer-peek policy.
2. Full session command routing, revision checks, safe per-seat state projections and disconnect/reconnect handling.
3. AI strategy, multiplayer transport and host management.
4. Flutter presentation layer after the engine/session boundaries are ready.
5. Resolve remaining game-design policies, including split aces and surrender timing.

**Development branch:** `develop`. Changes are committed in batches and verified against remote commit and file contents; run `dart analyze` and `dart test` locally after pulling.
