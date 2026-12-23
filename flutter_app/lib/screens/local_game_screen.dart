import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:material_ui/material_ui.dart';

import '../local/bet_input_validator.dart';
import '../local/chip_bet_model.dart';
import '../local/local_game_session.dart';
import '../theme/casino_theme.dart';
import '../widgets/blackjack_action_button.dart';
import '../widgets/chip_bet_selector.dart';
import '../widgets/table_control_dock.dart';
import 'blackjack_table_screen.dart';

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

  Future<void> _manageAiSeats() async {
    final game = widget.game;
    if (!game.canManageSeats) return;
    final entries = game.aiSeatPositions.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    if (entries.isEmpty) return;
    final choice = await showModalBottomSheet<(String, String)>(
      context: context,
      builder: (context) => SafeArea(child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(title: Text('Manage AI Seats'),
            subtitle: Text('Changes are available before bets are submitted.')),
          for (final entry in entries) ...[
            ListTile(title: Text('Seat ${entry.value}'),
              subtitle: Text('AI player ${entry.key}')),
            ListTile(key: ValueKey('remove-ai-${entry.key}'),
              leading: const Icon(Icons.person_remove_outlined),
              title: Text('Remove AI from Seat ${entry.value}'),
              onTap: () => Navigator.pop(context, (entry.key, 'remove'))),
            ListTile(key: ValueKey('take-ai-seat-${entry.key}'),
              leading: const Icon(Icons.event_seat_outlined),
              title: Text('Take Seat ${entry.value}'),
              subtitle: const Text('Remove AI and move your seat here'),
              onTap: () => Navigator.pop(context, (entry.key, 'take'))),
          ],
          ListTile(title: const Text('Cancel'),
            onTap: () => Navigator.pop(context)),
        ]),
      )),
    );
    if (!mounted || choice == null) return;
    final position = game.aiSeatPositions[choice.$1];
    if (position == null) return;
    _run(() {
      game.removeAi(choice.$1);
      if (choice.$2 == 'take') _localSeatPosition = position;
    });
  }

  Future<void> _selectEmptySeat(int position) async {
    if (!widget.game.canManageSeats) return;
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
    if (!mounted || !widget.game.canManageSeats) return;
    if (choice == 'move') {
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
      final proposed = _betUnits + chipUnits;
      final maximum = game.maximumBetUnits;
      final message = maximum != null && proposed > maximum
          ? 'Table maximum is ${BlackjackTableScreen.money(maximum)}.'
          : proposed > game.affordableBetUnits
              ? 'Not enough bankroll for that chip. Available: ${BlackjackTableScreen.money(game.affordableBetUnits)}.'
              : 'Unable to add that chip.';
      setState(() => _error = message);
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
      final maximum = game.maximumBetUnits;
      setState(() => _error = maximum != null && previous > maximum
          ? 'Table maximum is ${BlackjackTableScreen.money(maximum)}.'
          : 'Not enough bankroll to repeat that bet.');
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
    final rightControls = <Widget>[];
    final leftControls = <Widget>[];
    Widget? chips;
    Widget? betLabel;

    if (view.phase == SessionPhase.betting) {
      chips = ChipBetSelector(
        smallestChipUnits: game.smallestChipUnits,
        onChipSelected: _addChip,
        onClear: () => _setBet(0),
        onRepeat: _previousBetUnits == null ? null : _repeatBet,
        showManagement: false,
      );
      betLabel = Text('Current Bet: ${BlackjackTableScreen.money(_betUnits)}',
        key: const ValueKey('current-bet'),
        style: TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold));
      rightControls.add(FilledButton(
        onPressed: _placeBet,
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: const Color(0xFF123526),
          minimumSize: const Size(180, 44),
        ),
        child: const Text('Place Bet & Deal'),
      ));
    } else if (game.awaitingHumanInsurance) {
      rightControls.addAll([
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
        rightControls.add(const Text('Waiting for another player.'));
      }
      for (final action in PlayerAction.values) {
        if (!view.availableActions.contains(action)) continue;
        final button = BlackjackActionButton(
          action: action,
          onPressed: () => _run(() => game.act(action)),
        );
        if (action == PlayerAction.hit || action == PlayerAction.stand) {
          leftControls.add(button);
        } else {
          rightControls.add(button);
        }
      }
    } else if (view.phase == SessionPhase.settlementPending) {
      rightControls.addAll([
        Text('Settlement needs ${BlackjackTableScreen.money(view.contributionPerMemberUnits)} from each participant.'),
        FilledButton(
          onPressed: () => _run(game.fundSettlement),
          child: const Text('Fund Settlement'),
        ),
      ]);
    } else if (view.phase == SessionPhase.roundSettled) {
      rightControls.add(FilledButton(
        onPressed: () => _run(game.nextRound),
        child: const Text('Next Round'),
      ));
    } else if (view.phase == SessionPhase.idle && game.session.pool.needsReplenishment) {
      rightControls.add(FilledButton(
        onPressed: () => _run(game.replenishAndOpenBetting),
        child: const Text('Replenish Shared Pot'),
      ));
    }

    return PopScope(
      canPop: game.canLeave,
      child: Stack(children: [
        BlackjackTableScreen(
          view: view,
          viewerId: LocalGameSession.playerId,
          minimumBetUnits: game.minimumBetUnits,
          maximumBetUnits: game.maximumBetUnits,
          activeHandId: game.activeHumanHandId,
          localSeatPosition: _localSeatPosition,
          participantPositions: game.aiSeatPositions,
          onEmptySeatTap: game.canManageSeats ? _selectEmptySeat : null,
          controls: TableControlDock(
            chips: chips,
            leftActions: leftControls.isEmpty ? null : Wrap(
              spacing: 10, runSpacing: 8, children: leftControls),
            actions: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (betLabel != null) ...[
                  betLabel,
                  const SizedBox(height: 10),
                ],
                Wrap(alignment: WrapAlignment.end,
                  spacing: 10, runSpacing: 8, children: rightControls),
                if (view.phase == SessionPhase.betting) ...[
                  const SizedBox(height: 2),
                  Wrap(spacing: 4, children: [
                    TextButton(onPressed: () => _setBet(0),
                      child: const Text('Clear Bet')),
                    TextButton(onPressed: _previousBetUnits == null ? null : _repeatBet,
                      child: const Text('Repeat Bet')),
                  ]),
                ],
              ]),
            error: _error == null ? null : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB4AB)))),
          ),
        ),
        if (game.canManageSeats && game.aiSeatPositions.isNotEmpty)
          Positioned(top: 64, right: 16,
            child: OutlinedButton.icon(
              key: const ValueKey('manage-ai-seats'),
              onPressed: _manageAiSeats,
              icon: const Icon(Icons.event_seat_outlined),
              label: const Text('Manage AI Seats'),
            )),
      ]),
    );
  }
}
