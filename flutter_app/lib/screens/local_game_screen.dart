import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../local/bet_input_validator.dart';
import '../local/chip_bet_model.dart';
import '../local/local_game_session.dart';
import '../widgets/blackjack_action_button.dart';
import '../widgets/chip_bet_selector.dart';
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
  int? _previousBetUnits;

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

  void _setBet(int units) {
    setState(() {
      _bet.text = (units / 4).toStringAsFixed(2);
      _error = null;
    });
  }

  void _addChip(int chipUnits) {
    final game = widget.game;
    final current = BetInputValidator.validate(_bet.text,
        minimumUnits: 0, maximumUnits: null,
        affordableUnits: 4000000, smallestChipUnits: 1);
    if (!current.isValid) {
      setState(() => _error = 'Clear or correct the bet amount before adding chips.');
      return;
    }
    final next = ChipBetModel.addChip(current.units!, chipUnits,
        affordableUnits: game.affordableBetUnits,
        maximumUnits: game.maximumBetUnits);
    if (next == null) {
      setState(() => _error = 'That chip would exceed your bankroll or table maximum.');
      return;
    }
    _setBet(next);
  }

  void _repeatBet() {
    final previous = _previousBetUnits;
    if (previous == null) return;
    final game = widget.game;
    if (previous > game.affordableBetUnits ||
        (game.maximumBetUnits != null && previous > game.maximumBetUnits!)) {
      setState(() => _error = 'Your previous bet is no longer affordable or within table limits.');
      return;
    }
    _setBet(previous);
  }

  void _placeBet() {
    final game = widget.game;
    final result = BetInputValidator.validate(
      _bet.text,
      minimumUnits: game.minimumBetUnits,
      maximumUnits: game.maximumBetUnits,
      affordableUnits: game.affordableBetUnits,
      smallestChipUnits: game.smallestChipUnits,
    );
    if (!result.isValid) {
      setState(() => _error = result.message);
      return;
    }
    try {
      game.betAndDeal(result.units!);
      setState(() {
        _previousBetUnits = result.units;
        _error = null;
      });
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
    final controls = <Widget>[];

    if (view.phase == SessionPhase.betting) {
      controls.addAll([
        ChipBetSelector(
          smallestChipUnits: game.smallestChipUnits,
          onChipSelected: _addChip,
          onClear: () => _setBet(0),
          onRepeat: _previousBetUnits == null ? null : _repeatBet,
        ),
        SizedBox(
          width: 180,
          child: TextField(
            controller: _bet,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Bet amount'),
            onSubmitted: (_) => _placeBet(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        ),
        FilledButton(
          onPressed: _placeBet,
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
      }
      for (final action in PlayerAction.values) {
        if (!view.availableActions.contains(action)) continue;
        controls.add(BlackjackActionButton(
          action: action,
          onPressed: () => _run(() => game.act(action)),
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
        minimumBetUnits: game.minimumBetUnits,
        maximumBetUnits: game.maximumBetUnits,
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
          ],
        ),
      ),
    );
  }
}
