# DanJay's Blackjack

A casual, player-hosted multiplayer Blackjack game built with a Dart rules/economy engine and a Flutter interface. Human players and named AI opponents share a pot; the long-term vision includes optional authenticated, portable in-game bankrolls. **This is play money, not real-money gambling.**

> **New conversation / developer handoff:** Read **Current checkpoint**, **Next work**, **Product vision and decisions**, **Roadmap**, and **GitHub MCP workflow** below before editing code. The repository is the source of truth for implementation details. This README records agreed direction; planned items are not necessarily implemented.

## Current checkpoint (updated December 2026)

- **Development branch:** `develop` in `Danj9411/DanJays-Blackjack`. `main` is for promoted milestones.
- **Implemented:** Dart Blackjack rules, funded shared-pot economy, settlement/recovery safeguards, LAN host/protocol backend, AI names/personality engine, playable local Flutter casino table, AI seat-management menu, and **persistent local host settings**.
- **User-verified:** Flutter analyzer clean and **124 Flutter tests passed** at the latest reported checkpoint; on Windows the game was closed and reopened and host settings were restored successfully. This is a historical test report, **not a guarantee about later commits**.
- **Not finished:** Full side-bet UI/integration, Flutter multiplayer host/join experience, durable player identity, wallet service, verified sessions, internet connectivity, Android validation, release packaging.
- **Immediate next feature:** **Side bets**. Core rules have an initial side-bet implementation/provisions, and AI personalities have side-bet preferences, but the playable Flutter table does **not yet provide the complete side-bet experience**. Add persistent host enable/disable setting, main/side wager controls, AI integration, settlement presentation, and regression tests. Do not confuse backend support with completed UI functionality.
- **Most recent known checkpoint commit before this documentation update:** `fdff9e483d95cd5e61c8cd2ac00e85fb0820a596` (async shared-preferences test mock import). Check `develop` HEAD before any new work.
- **Working style:** Implement meaningful, reviewable changes with tests; user runs analyzer/test suites on Windows and reports results. Do not claim tests passed merely because a GitHub commit succeeded. Explain next steps in plain language. Preserve working visual geometry unless the task explicitly requires changing it.

## Product vision and non-negotiable design decisions

- **Casual, not competitive:** Classic green casino felt and gold accents initially; future interchangeable table themes. Windows and Android are active targets. Mobile landscape-only; desktop resizable. Steam and mobile-store distribution eventually; Linux, macOS, and iOS deferred.
- **Player-hosted multiplayer:** One of the players runs the authoritative Blackjack session. LAN is first; internet multiplayer is required eventually, with connection/discovery/relay decisions deferred. A separate wallet service must **not** become the game host.
- **Human and AI seats:** Any seat can hold a human or AI. The existing crescent seating, card visibility, betting controls, and seat-click menus are carefully tuned. Keep occupied AI management in the **seat menu**, not new top-level buttons. Other players' cards are public; only the dealer hole card is hidden.
- **Game rules and money:** The Dart core owns legal actions, card state, wagers, payouts, and settlement. Quarter-unit currency accounting; shared pot with reserve and equal shortfall contributions; safeguarded settlement stages, insurance/even money, split/double/surrender, disconnect/reconnect, Color Up, and clearly distinct **Forfeit & Leave**. Do not let UI or AI directly create/alter player money outside the rules/ledger.
- **Reconnect:** A disconnected player may return much later and retain their bankroll, subject to established session/removal/settlement rules. Default turn timer 20 seconds; reconnect grace twice configured turn timer. Do not remove players with unresolved obligations. Forfeiture is not normal Color Up.
- **AI personalities:** Six original presets: `Conservative`, `Aggressive`, `Balanced`, `Chaos`, `BasicHero`, `FunGuy`. Keep betting, side-betting, and playing strategy as separate dimensions. AI personality selection and explanations live in occupied-seat management. The separate custom betting control was removed from the UI; future host-created custom personality presets should use the **same selector**, and be casual-only.
- **AI names:** Original 2025 Python project provided name families Dan, Jul, Ara, Sam, Gab, Shel, Kry. **Exclude the entire Jun family** and **exclude `Junoa`**; currently 69 allowed names. Random unique names are independent of personality. Preserve existing catalog unless explicitly asked to change it.
- **Side bets:** First release uses only the originally specified side bet, but the design must allow more types later. Side wagers use the same table min/max and shared pot; honor affordability, reserve, payout-stage funding, and settlement safeguards. Host should be able to toggle side bets in persistent settings. UI needs a clear separate betting target/amount and payout feedback. AI side-bet preferences must connect to the actual feature. **This is the next major implementation milestone.**
- **Persistent host preferences:** Already implemented and manually verified on Windows with Flutter `shared_preferences` async storage: minimum/maximum wager, smallest chip, deck count, and dealer soft-17 setting. Newly added settings (such as side bets) should persist and default safely.

## Verified versus casual economy (planned, not yet implemented)

Two strictly separate modes:

| Casual game | Verified game |
| --- | --- |
| Guests and local play money allowed | Every human player authenticated |
| Offline play available | Wallet service required and reachable |
| Custom and official AI personalities | Only officially approved AI personalities |
| No effect on verified wallets | Session settlements update portable verified wallets |

- **Never mix** verified and unverified money/players within a game. Game mode cannot switch mid-session.
- **Identity:** Each player eventually has an internal DanJay account ID independent of display name. Steam authentication/SteamID linking is an intended option, not the only method; Android/non-Steam players need an alternative. Local guests can play casual only. A claimed ID is not proof of identity.
- **Wallet service:** Initially a minimal Dart/SQLite service on the owner's **Windows 10 Pro home server**, LAN-only for development. It stores verified balances, authenticated account links, transaction ledger, session fund reservations, settlements, and reward grants. Internet exposure later needs appropriate maintenance/security; Windows 10's normal support has ended. The service does **not** deal cards, run AI, or replay full matches.
- **Trust model:** Protect against normal-feature loopholes, duplicate/lost transactions, unaffordable bets, repeated rewards, and reconnect/settlement errors. Do **not** prioritize defenses against malicious modified executables, runtime memory editing, or fabricated game histories. Players choose trusted hosts. Optional ledger-based suspicious-wallet flags are a low-priority future idea.
- **Verified AI funding (agreed):** Each approved AI in a verified session receives a **temporary bankroll equal to the host's verified bankroll snapshot**, without debiting the host. AI plays normally through the shared pot. AI net losses introduce verified play money to human players; AI net winnings remove it when the session ends. AI bankroll is discarded at session close, **not deposited into a wallet**. No negative bankrolls; unresolved AI wagers/pot obligations must be settled before removal. **Hosts may remove/replace/refund fresh AI bankrolls**; do not add an artificial anti-refresh limit. Record starting/ending AI amounts and net issuance/removal in session ledger. The host's bankroll size is a funding reference, not a guarantee of identical betting patterns.
- **Verified progression:** Wallet balance is a social/progression indicator, not a pure measure of Blackjack skill. Initial account grant **TBD**; daily login reward amount/frequency details **TBD**, planned relatively soon; future minigame rewards **TBD**. All grants must be authorized by wallet service and recorded once with transaction IDs. No direct client-side balance writes.
- **Interrupted verified sessions:** Persist recoverable session/settlement state. If never resumed or not resumed within a **TBD deadline**, on the host's next launch submit outstanding final settlements to the wallet server **when reachable**; if offline, retain a retry queue. Make settlement idempotent and do not lose or double-credit funds. The precise timeout and unrecovered-session settlement policy still need implementation design.
- **Wallet service unavailable:** No new verified gameplay; casual games remain available. Pending verified settlement submissions must be retained until connectivity returns.
- **Cross-host portable bankrolls:** A player authenticates and carries the same verified wallet across trusted player-hosted sessions; wallet service handles reservations and final settlement, not per-card decisions.

## Roadmap (status is deliberately conservative)

### Completed / implemented foundation
- [x] Dart Blackjack rules, cards/shoe, natural 21, insurance/even money, Hit/Stand/Double/Split/Surrender.
- [x] Shared-pot, escrow, settlement shortfall/recovery, Forfeit & Leave, reconnection safeguards, and extensive core tests.
- [x] LAN hosting/protocol core with remote actions, seat connections, and stress/edge-case tests; **not yet fully surfaced in Flutter**.
- [x] Playable local Flutter green-felt table, human/AI seats, betting controls, and casino UI iterations.
- [x] AI name pool (69 approved names) and six personalities with in-seat selector.
- [x] Persist host table settings across Windows app restarts; 124 Flutter tests passed at last user report.

### Next: complete the actual Blackjack experience
- [ ] **Side-bet milestone A:** Add `Enable Side Bets` to host settings, persist it, disable safely by default until UI ready, and test settings reload.
- [ ] **Side-bet milestone B:** Add human side-bet wagering UI (distinct main/side targets and amounts), combined affordability checks, outcome/payout feedback, and settlement tests. Reuse existing side-bet rules rather than creating a second economy.
- [ ] **Side-bet milestone C:** Connect all six AI personalities' side-bet choices, including probability/amount behavior, to real wagers; test insufficient bankroll and disabled side bets.
- [ ] Complete/verify all local actions and UI: split hands, insurance/even money, surrender, shortfalls, Forfeit & Leave, player/dealer totals, game ending/restart, narrow landscape layouts.
- [ ] Extended local regression/stress runs including many AI rounds, bankroll exhaustion, interrupted settlements, and no money duplication/deletion.

### Next foundations and multiplayer
- [ ] Persistent local player profile: stable internal ID, editable display name, guest mode, safe reload, and tests. Design identity-provider abstraction for Steam and other logins.
- [ ] Finish Flutter LAN multiplayer UX: host/join, seat assignment, remote betting/actions/insurance, AI mix, reconnection and settlement dialogs, errors and status; test with real separate devices.
- [ ] Finish local gameplay polish while preserving current usable table layout.

### Wallet and verified play
- [ ] Build small Dart/SQLite wallet server with schema, migrations, ledger, idempotent atomic transactions, backups, basic admin/recovery, and LAN deployment on Windows 10 Pro.
- [ ] Authenticate verified accounts (Steam ticket verification where supported, alternative non-Steam login), account linking/recovery, authenticated wallet queries.
- [ ] Initial wallet grant (amount TBD), daily login grant (amount and reset rules TBD), one-time eligibility enforcement and ledger tests.
- [ ] Add locked casual/verified game modes and authenticated joining; never mix money or guest/verified players.
- [ ] Implement verified AI temporary funding, approved-only personalities, refresh/replacement behavior, net issuance/burn accounting, and safe unsettled-funds handling.
- [ ] Connect verified player wallet reservations and final Blackjack settlements, including shared pot and disconnect/forfeiture cases.
- [ ] Persist recoverable sessions; host restart recovery, timeout policy TBD, queued final settlements when wallet service unreachable, idempotent retry, cross-host bankroll tests.

### Distribution and later development
- [ ] Internet multiplayer host discovery/invites and NAT/relay approach; keep player-hosted architecture and low server cost.
- [ ] Android landscape touch/layout, app lifecycle/reconnect, authentication, and packaging; Windows installer/release testing.
- [ ] Steamworks integration, Steam distribution; Android marketplace release. Privacy, account deletion, backups, version compatibility, accessibility, onboarding, release QA.
- [ ] Saved preferred seats, audio/visual preferences, optional alternate felt/card/chip themes and sound effects.
- [ ] Host-created custom AI personality editor/persistence for casual games, integrated with existing personality selector.
- [ ] Verified player profiles/statistics, optional public bankroll display, social/leaderboard features (later).
- [ ] Minigames granting **server-authorized** verified rewards (longer term); potential additional casino games and ledger anomaly flags.
- [ ] macOS, iOS, Linux are deferred; not active development targets.

## Existing backend features (technical reference)

### Blackjack gameplay
- Configurable card shoe, physical card identities, reshuffling at round boundaries, and deterministic test shoes.
- Dealer rules, hidden dealer hole card in player-facing table views, hand scoring, natural Blackjack, Hit, Stand, Double Down, Split, and Surrender.
- Insurance, even money, and the **core** initial side-bet implementation (not yet complete in Flutter UI).
- Multiple rounds per session, betting readiness, turn deadlines, and session events.
- AI players can bet, ready, and make gameplay decisions during managed LAN sessions.

### Shared-pot economy
- Player bankrolls, a shared pot, wager escrow, payouts, and quarter-unit accounting.
- Minimum reserve requirements, equal contributions to cover settlement shortages, and protected settlement stages.
- Color Up, Forfeit & Leave, disconnection-related departure handling, and safeguards against duplicate payments.
- Remote settlement approvals, Add Funds requests, host-only verified deposit confirmation, and optional automatic settlement after approvals.
- Player-specific recovery status for the interface. **An Add Funds request does not create money**; the hosting application must independently verify a deposit before crediting it.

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
- `flutter_app/`: Flutter desktop/mobile application, local game/session, widgets, settings, and widget tests.
- `docs/`: Project design/reference documents, including **Technical Architecture Specification v1.3** (historical baseline; newer decisions in this README take precedence where they differ).
- `example/main.dart`: Original engine demonstration, kept unchanged.
- `example/interactive_playtest.dart`: Interactive console playtest.

## Run locally and verify

From repository root on Windows PowerShell:

```powershell
git checkout develop
git pull origin develop

dart pub get
cd flutter_app
flutter pub get
cd ..

dart analyze
dart test
cd flutter_app
flutter analyze
flutter test
flutter run -d windows
```

For the console playtest, from root:

```powershell
dart run example/interactive_playtest.dart
```

The original demonstration is `dart run example/main.dart`. Flutter plugins on Windows may require **Windows Developer Mode** for symlink support (`start ms-settings:developers`). When Flutter dependencies change, run `flutter pub get` **before** root analysis. Tests run on the project owner's Windows machine; a GitHub commit does not prove tests ran in CI. After a failure, fix the actual cause and update stale tests when intended UI text/behavior changes. Do not hide analyzer warnings.

## Architecture and safety notes

- `BlackjackRound` owns game rules and cards; `FundedRound` coordinates wagers and settlement; `BlackjackSession` owns the multi-round lifecycle.
- Betting proposals are not charged until the protected funded-round start.
- The session event journal is trusted, in-memory state, **not** a durable public audit feed. Do not expose raw events to untrusted clients. Durable verified-session recovery is future work.
- Do not send raw `BlackjackRound` objects to remote players. Use player-specific table projections so the dealer's hidden card and private information stay hidden.
- The LAN host is authoritative for gameplay. Deposit verification remains a trusted host-application responsibility in the existing core, not a client message; the future verified wallet service will independently authorize persistent wallet mutations.
- No actual-money exchange, wagering, or withdrawal is part of this design. Wallet values are virtual in-game progression currency.

## GitHub MCP workflow for a fresh Copilot conversation

This repository has been successfully edited for many iterations via the **GitHub MCP connector** rather than requiring the user to paste entire files. The following are **discovery hints, not guaranteed callable tool names in every conversation**:

1. Repository: owner `Danj9411`, repo `DanJays-Blackjack`, branch `develop` (`refs/heads/develop`). Do not accidentally edit `main`.
2. Discover the GitHub connector via available tool discovery, historically path **`connectors/GithubMCP01`**, with keywords such as `get_file_contents`, `create_or_update_file`, `push_files`, `get_commit`. The connector may need to be rediscovered in a new conversation; use the **actual returned tool schemas**.
3. Read current `README.md`, relevant code and tests using `GitHub.get_file_contents` on `refs/heads/develop` before proposing edits. For a single-file update, obtain the **current blob SHA** and pass it to `GitHub.create_or_update_file`. For multi-file commits use `GitHub.push_files` with complete updated file contents. If a read returns no content, verify ref/path and retry deliberately.
4. Use meaningful commit messages, then verify the commit or branch HEAD with `GitHub.get_commit` (and optionally re-read changed files). Never claim a push succeeded without tool confirmation.
5. User pulls locally with `git pull origin develop` and runs the Dart/Flutter analyzer and tests. Ask for logs **only after** providing an implementation when a real error requires diagnosis. Preserve all existing tests and update them when behavior legitimately changes.
6. **Never include tokens, API keys, private wallet secrets, or authentication credentials in GitHub commits or in public documentation.** GitHub MCP access is tool-mediated; this README does not contain credentials or grant access by itself.
7. In a new conversation, use this README as the project handoff, inspect live code before editing, state the immediate next step in plain English, and avoid reopening already-settled design choices unless implementation reveals a concrete conflict.

**Branch workflow:** `main` holds promoted milestones; development and iterative testing happen on `develop`. Keep this README's checkpoint and roadmap updated as milestones are completed so a future conversation can resume accurately.
