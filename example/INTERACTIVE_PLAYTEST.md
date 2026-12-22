# Interactive playtest

This is a separate local, text-based playable client for the core engine. It does **not** modify the original console prototype or require Flutter.

From the repository root:

```powershell
git pull origin develop
dart pub get
dart run example/interactive_playtest.dart
```

Choose 0 to 6 AI opponents at launch. The human and each bot start with $1,000 before their proportional shared-pot buy-ins. All use a randomized four-deck shoe and a $1.25 table minimum, with money tracked in $0.25 units. Bots automatically wager, ready, decline insurance, and play their hands. The local host prompts for equal settlement contributions when needed. Each bot has a stable internal ID and a randomly assigned display name from an in-code name list. Their betting multipliers are currently demonstration values (1x, 2x, etc.), configurable via `AiBettingProfile` in code. The name source is replaceable with a file loader in a future phase.

This is not network multiplayer, authentication, or a complete basic-strategy implementation. The playtest cannot add external bankroll during an active round. Please report analyzer and test failures with their exact output.
