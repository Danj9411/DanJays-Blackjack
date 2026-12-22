import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../local/bet_input_validator.dart';
import '../local/chip_bet_model.dart';
import '../local/local_game_session.dart';
import '../theme/casino_theme.dart';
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
  int _betUnits = 0;
  int? _previousBetUnits;
  int _localSeatPosition = 4;
  String? _error;

  @override
  void dispose() {
    widget.game.cancelUnfundedBetting();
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

  Future<void> _selectEmptySeat(int position) async {
    if (widget.game.playerView.phase != SessionPhase.betting) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(title: Text('Seat $position'), subtitle: const Text('Empty seat')),
          ListTile(key: const ValueKey('move-here'),
            title: const Text('Move Here'),
            onTap: () => Navigator.pop(context, 'move')),
          ListTile(key: const ValueKey('add-ai-here'),
            title: const Text('Add AI Here'),
            onTap: () => Navigator.pop(context, 'add-ai')),
          ListTile(title: const Text('Cancel'),
            onTap: () => Navigator.pop(context, 'cancel')),
        ],
      )),
    );
    if (!mounted || widget.game.playerView.phase != SessionPhase.betting) return;
    if (choice == 'move') {
      // An occupied bot position cannot be selected for a human move.
      if (widget.game.aiSeatPositions.containsValue(position)) return;
      setState(() => _localSeatPosition = position);
    } else if (choice == 'add-ai') {
      _run(() => widget.game.addAiAtSeat(position,
        localSeatPosition: _localSeatPosition));
    }
  }

  void _setBet(int units) {
    setState(() {
      _betUnits = units;
      _error = null;
    });
  }

  void _addChip(int chipUnits) {
    final game = widget.game;
    final next = ChipBetModel.addChip(_betUnits, chipUnits,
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
      (_betUnits / 4).toStringAsFixed(2),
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
        _betUnits = 0;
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
    final gold = CasinoPalette.classicGreen.accent;
    final controls = <Widget>[];

    if (view.phase == SessionPhase.betting) {
      controls.add(Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('Current Bet: ${BlackjackTableScreen.money(_betUnits)}',
              key: const ValueKey('current-bet'),
              style: TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ChipBetSelector(
            smallestChipUnits: game.smallestChipUnits,
            onChipSelected: _addChip,
            onClear: () => _setBet(0),
            onRepeat: _previousBetUnits == null ? null : _repeatBet,
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _placeBet,
            style: FilledButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: const Color(0xFF123526),
              minimumSize: const Size(180, 44),
            ),
            child: const Text('Place Bet & Deal'),
          ),
        ],
      ));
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
        localSeatPosition: _localSeatPosition,
        participantPositions: game.aiSeatPositions,
        onEmptySeatTap: view.phase == SessionPhase.betting ? _selectEmptySeat : null,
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
