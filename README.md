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
- **Betting and readiness:** `openBetting(playerIds, timeout: ...)`, `submitBet(playerId, units)`, `withdrawBet(playerId)`, `markReady(playerId)`, `unready(playerId)` and `cancelBetting()`. Bets are proposals until everyone is ready; the final ready action attempts to start a funded round through the existing protected ledger. Bets must meet `PoolLedger.minimumBetUnits`, and all ready bets are revalidated at round startup. Withdrawals require unreadying first.
- **Optional betting deadline:** `expireBetting()` cancels expired windows without charging anyone or auto-readying players. The host must poll it when idle.
- **Session event journal:** immutable `SessionEvent` records with session-local sequence numbers for committed betting, withdrawals, readiness, round startup, insurance prompts, session-routed actions, settlement and round closure. Read through `events` or `eventsAfter(sequence)`. Use `session.act`, `session.chooseInsurance` and `session.fundPendingSettlement` to capture individual transitions; direct `FundedRound` calls are not automatically journaled (call `observeRoundStatus()` to detect settlement status). Failed commands do not generate acceptance events.
- Dart regression tests for gameplay, card identity, economy, settlement, rollback, lifecycle, betting readiness, deadlines and events.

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
- `BlackjackSession` coordinates lifecycle and pre-round readiness, with trusted wrappers for actions. `completeRound()` is allowed only after a funded round is fully settled.
- `submitBet` does not debit funds; `FundedRound.start()` validates and commits initial stakes once all participants are ready.
- The event journal is **in-memory, unbounded and trusted-only**, not a durable audit log or a network-safe public feed. Events can include player identifiers and bet amounts. Never broadcast it to clients without authorization and redaction.
- Public `BlackjackRound` objects expose the hole card to trusted engine code. Never send them directly to remote clients; a future projection layer must redact hidden information.

## Next work

1. Side-bet decision windows and dealer-peek policy (side-bet payout rules still require explicit design decisions).
2. Full session command routing, revision checks, safe per-seat state projections and disconnect/reconnect handling.
3. AI strategy, multiplayer transport and host management.
4. Flutter presentation layer after the engine/session boundaries are ready.
5. Resolve remaining game-design policies, including split aces and surrender timing.

**Development branch:** `develop`. Changes are committed in batches and verified against remote commit and file contents; run `dart analyze` and `dart test` locally after pulling.
