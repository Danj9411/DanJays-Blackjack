# Interactive playtest

This is a separate, local, text-based playable client for the core engine. It does **not** modify the existing console prototype or require Flutter.

From the repository root:

```powershell
git pull origin develop
dart pub get
dart run example/interactive_playtest.dart
```

Enter dollar wagers in multiples of $0.25. The demo starts with one player, a $1,000 bankroll before the pool buy-in, a $1.25 minimum main/side bet, and a randomized four-deck shoe. Side bets are optional. The client displays your hand, the dealer's visible cards, available actions, pot and reserve, and prompts to fund settlement shortfalls. The original side bet pays 9:1 profit for matching suits, matching ranks, or a three-card straight.

This is an early playtest, not multiplayer, a graphical UI, or a real-money game. It currently cannot add external bankroll during an active round, and it does not offer table configuration. If a settlement contribution is unaffordable, quit and restart the demo. Please report any analyzer/test failures with their exact output.
