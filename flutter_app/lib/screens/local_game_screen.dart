import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../local/local_game_session.dart';
import '../theme/casino_theme.dart';
import 'blackjack_table_screen.dart';

/// Owns a local game for the duration of this route. Unsettled rounds cannot
/// be discarded using Back; the backend must settle them first.
class LocalGameScreen extends StatefulWidget {
  const LocalGameScreen({super.key, required this.game});

  final LocalGameSession game;

  @override
  State<LocalGameScreen> createState() => _LocalGameScreenState();
}

class _LocalGameScreenState extends State<LocalGameScreen> {
  late final TextEditingController _bet;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bet = TextEditingController(
      text: BlackjackTableScreen.money(widget.game.minimumBetUnits).substring(1),
    );
  }

  @override
  void dispose() {
    widget.game.cancelUnfundedBetting();
    _bet.dispose();
    super.dispose();
  }

  int? _betUnits() {
    final text = _bet.text.trim();
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
    if (match == null) return null;
    final dollars = int.tryParse(match.group(1)!);
    final cents = int.tryParse((match.group(2) ?? '').padRight(2, '0')) ?? 0;
    if (dollars == null || dollars > 1000000 || cents % 25 != 0) return null;
    final units = dollars * 4 + cents ~/ 25;
    final game = widget.game;
    return units >= game.minimumBetUnits &&
            units <= game.affordableBetUnits &&
            (game.maximumBetUnits == null || units <= game.maximumBetUnits!) &&
            units % game.smallestChipUnits == 0
        ? units
        : null;
  }

  void _run(void Function() operation) {
    try {
      operation();
      setState(() => _error = null);
    } on StateError catch (error) {
      setState(() => _error = error.message);
    } on ArgumentError catch (error) {
      setState(() => _error = error.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final view = game.playerView;
    final gold = CasinoPalette.classicGreen.accent;
    final controls = <Widget>[];

    if (view.phase == SessionPhase.betting) {
      controls.addAll([
        Text('Table minimum: ${BlackjackTableScreen.money(game.minimumBetUnits)}'),
        Text(game.maximumBetUnits == null
            ? 'Table maximum: Not configured'
            : 'Table maximum: ${BlackjackTableScreen.money(game.maximumBetUnits!)}'),
        Text('Maximum affordable wager: ${BlackjackTableScreen.money(game.affordableBetUnits)}'),
        Text('Smallest chip: ${BlackjackTableScreen.money(game.smallestChipUnits)}'),
        SizedBox(
          width: 180,
          child: TextField(
            controller: _bet,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Bet amount'),
          ),
        ),
        FilledButton(
          onPressed: () {
            final units = _betUnits();
            if (units == null) {
              setState(() => _error = 'Enter a wager within table limits and bankroll, in smallest-chip increments.');
              return;
            }
            _run(() => game.betAndDeal(units));
          },
          child: const Text('Place Bet & Deal'),
        ),
      ]);
    } else if (game.awaitingHumanInsurance) {
      controls.addAll([
        const Text('Dealer shows an Ace. Choose insurance:'),
        OutlinedButton(
          onPressed: () => _run(() => game.chooseInsurance(InsuranceChoice.none)),
          child: const Text('No Insurance'),
        ),
        OutlinedButton(
          onPressed: () => _run(() => game.chooseInsurance(InsuranceChoice.insurance)),
          child: const Text('Insurance'),
        ),
        if (game.canTakeEvenMoney)
          OutlinedButton(
            onPressed: () => _run(() => game.chooseInsurance(InsuranceChoice.evenMoney)),
            child: const Text('Even Money'),
          ),
      ]);
    } else if (view.phase == SessionPhase.playerTurns) {
      if (view.availableActions.isEmpty) {
        controls.add(const Text('Waiting for another player.'));
      } else {
        final hands = [
          for (final seat in view.seats)
            if (seat.playerId == LocalGameSession.playerId) ...seat.hands,
        ];
        final index = hands.indexWhere((hand) => hand.handId == game.activeHumanHandId);
        if (index >= 0) {
          controls.add(Text('Choose an action for Hand ${index + 1}',
              style: TextStyle(color: gold, fontWeight: FontWeight.bold)));
        }
      }
      for (final action in PlayerAction.values) {
        if (!view.availableActions.contains(action)) continue;
        controls.add(OutlinedButton(
          onPressed: () => _run(() => game.act(action)),
          child: Text(action.name),
        ));
      }
    } else if (view.phase == SessionPhase.settlementPending) {
      controls.addAll([
        Text('Settlement needs ${BlackjackTableScreen.money(view.contributionPerMemberUnits)} from each participant.'),
        FilledButton(
          onPressed: () => _run(game.fundSettlement),
          child: const Text('Fund Settlement'),
        ),
      ]);
    } else if (view.phase == SessionPhase.roundSettled) {
      controls.add(FilledButton(
        onPressed: () => _run(game.nextRound),
        child: const Text('Next Round'),
      ));
    } else if (view.phase == SessionPhase.idle && game.session.pool.needsReplenishment) {
      controls.add(FilledButton(
        onPressed: () => _run(game.replenishAndOpenBetting),
        child: const Text('Replenish Shared Pot'),
      ));
    }

    return PopScope(
      canPop: game.canLeave,
      child: BlackjackTableScreen(
        view: view,
        viewerId: LocalGameSession.playerId,
        activeHandId: game.activeHumanHandId,
        controls: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: controls,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Color(0xFFFFB4AB))),
            ],
            if (!game.canLeave) ...[
              const SizedBox(height: 8),
              Text('Finish settlement before leaving the table.',
                  style: TextStyle(color: gold)),
            ],
          ],
        ),
      ),
    );
  }
}
