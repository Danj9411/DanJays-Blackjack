# DanJay's Blackjack: Milestone 1, foundation 0.1.0

**Reference:** Technical Architecture Specification v1.3.

This is the first implementation slice of a clean **pure Dart game-rules package**. It intentionally has no GUI or console input. The example simply exercises the engine. It is **not** a playable finished app and M1 is not yet complete.

## Contents
- Cards, shoe with discard-only emergency reshuffle, hand evaluation, dealer behavior.
- Two-pass one-card-at-a-time dealing and dealer hole-card public projection.
- Hit / Stand / Double / Split / Surrender, with action legality and hand outcomes.
- Natural blackjack distinguished from a 21 created by splitting.
- RulesConfig and deterministic ordered shoe for tests.
- Unit tests and simple automated demonstration.

## Important architectural boundary
`RoundSeat.additionalStakeUnits` is an abstract allowance for **additional equal stakes**. No money is moved here. M2's economy layer will authorize each Double/Split by committing an actual wager and ensure atomicity with card actions. Do not expose this rules object directly to network clients; M3/M5 will add sanitized state projections and an authoritative command handler.

## How to run on your Windows PC
1. Install Dart SDK (or Flutter, which bundles Dart).
2. Extract ZIP and open a terminal in `danjays_blackjack_m1_v13`.
3. `dart pub get`
4. `dart analyze`
5. `dart test`
6. `dart run example/main.dart`

This environment did not have the Dart SDK, so the package was **not compiled or tested here**. The first local test run is required before calling the implementation validated.

## Deferred to later milestones
- Pot / bankroll / insurance / even-money / side-bet / payout / pity-money logic.
- Betting phase, side-bet and insurance prompts, timer policy, disconnect handling.
- AI strategy implementation, local pass-and-play, GUI, WebSocket transport, host migration.
- Immutable command-driven state machine, event journal and authenticated per-seat projections.

## Known M1 follow-up items
- Add full phase orchestration (Betting, Side Bets, Insurance, Dealer Peek, Natural Settlement) around the rules-only round.
- Add explicit split-aces and surrender timing policy to game-design rules.
- Make round transitions transactional so a shoe exhaustion error cannot leave partially mutated state.
- Introduce a shoe test fixture to verify reshuffle without duplicating cards in play.
