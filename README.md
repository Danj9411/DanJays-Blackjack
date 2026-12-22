# DanJay's Blackjack

A casual, player-hosted multiplayer Blackjack project with human players, AI opponents, and a shared-pot economy.

**Current status:** The Dart gameplay and LAN backend milestone is implemented and covered by automated tests. The project is **not yet a finished graphical game**. Flutter UI development is next.

**Design reference:** Technical Architecture Specification v1.3. This README describes implemented behavior, not every future design goal.

## Backend features

### Blackjack gameplay
- Configurable card shoe, physical card identities, reshuffling at round boundaries, and deterministic test shoes.
- Dealer rules, hidden dealer hole card in player-facing table views, hand scoring, natural Blackjack, Hit, Stand, Double Down, Split, and Surrender.
- Insurance, even money, and the initial side-bet implementation.
- Multiple rounds per session, betting readiness, turn deadlines, and session events.
- AI players can bet, ready, and make gameplay decisions during managed LAN sessions.

### Shared-pot economy
- Player bankrolls, a shared pot, wager escrow, payouts, and quarter-unit accounting.
- Minimum reserve requirements, equal contributions to cover settlement shortages, and protected settlement stages.
- Color Up, Forfeit & Leave, disconnection-related departure handling, and safeguards against duplicate payments.
- Remote settlement approvals, Add Funds requests, host-only verified deposit confirmation, and optional automatic settlement after approvals.
- Player-specific recovery status for the future interface. **An Add Funds request does not create money**; the hosting application must independently verify a deposit before crediting it.

### Player-hosted LAN
- A player's computer hosts the authoritative game session; no dedicated cloud server is required for the LAN design.
- Invitations bind remote connections to player seats. Commands use revision and replay checks.
- Player-specific table snapshots protect hidden information and private financial details.
- Reconnection grace periods and safe handling of disconnected players with unsettled wagers.
- Malformed requests, oversized messages (including messages without a newline), partial messages, and unexpected connection failures are covered by host protections and tests.
- Host migration and an on-prem relay are **not implemented** in this milestone.

## Project structure

- `lib/src/`: Dart rules, sessions, economy, AI, and LAN host implementation.
- `lib/danjays_blackjack_core.dart`: Public core exports.
- `test/`: Automated unit, integration, and multiplayer regression tests.
- `example/main.dart`: Original engine demonstration, kept unchanged.
- `example/interactive_playtest.dart`: Interactive console playtest.

## Run locally

Install the Dart SDK, then from the repository root:

```bash
dart pub get
dart analyze
dart test
```

For the existing console playtest:

```bash
dart run example/interactive_playtest.dart
```

The original engine demonstration remains available with `dart run example/main.dart`.

The repository's tests are executed locally by the project owner; a GitHub commit alone does not mean the tests were run in CI.

## Architecture and safety notes

- `BlackjackRound` owns game rules and cards; `FundedRound` coordinates wagers and settlement; `BlackjackSession` owns the multi-round lifecycle.
- Betting proposals are not charged until the protected funded-round start.
- The session event journal is trusted, in-memory state, **not** a durable public audit feed. Do not expose raw events to untrusted clients.
- Do not send raw `BlackjackRound` objects to remote players. Use player-specific table projections so the dealer's hidden card and private information stay hidden.
- The LAN host is authoritative. Deposit verification remains a trusted host-application responsibility, not a client message.

## Next milestone: Flutter GUI

1. Establish the Flutter application shell and connect it to the existing Dart core without changing the original console prototype.
2. Build the table view, cards, player controls, and betting interactions.
3. Add hosting, joining, AI seat configuration, and reconnecting screens.
4. Show settlement recovery, approval, Add Funds, and Forfeit & Leave states clearly.
5. Test the interface against the existing backend, then expand device-to-device testing.

**Branch workflow:** `main` holds promoted milestones; new development happens on `develop`. After pulling changes, run `dart analyze` and `dart test` before promoting another milestone.
