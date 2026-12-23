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

  String _personalityName(AiPersonality personality) => switch (personality) {
    AiPersonality.conservative => 'Conservative',
    AiPersonality.aggressive => 'Aggressive',
    AiPersonality.balanced => 'Balanced',
    AiPersonality.chaos => 'Chaos',
    AiPersonality.basicHero => 'BasicHero',
    AiPersonality.funGuy => 'FunGuy',
  };

  Future<void> _changeAiPersonality(String id) async {
    final game = widget.game;
    if (!game.canManageSeats) return;
    final current = game.aiPersonalities[id];
    if (current == null) return;
    final selected = await showModalBottomSheet<AiPersonality>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(title: Text('${game.aiNames[id] ?? id} - Personality'),
            subtitle: const Text('Choosing a preset resets custom betting settings.')),
          for (final personality in AiPersonality.values)
            ListTile(
              key: ValueKey('ai-personality-${personality.name}'),
              title: Text(_personalityName(personality)),
              leading: Icon(personality == current
                ? Icons.radio_button_checked : Icons.radio_button_unchecked),
              selected: personality == current,
              onTap: () => Navigator.pop(context, personality),
            ),
          TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ],
      )),
    );
    if (!mounted || selected == null || !game.canManageSeats) return;
    _run(() => game.configureAiPersonality(id, selected));
  }

  Future<void> _configureAi(String id) async {
    final game = widget.game;
    if (!game.canManageSeats) return;
    final current = game.aiBettingProfiles[id];
    if (current == null) return;
    var multiplier = current.mainBetMultiplier;
    var sideBet = current.placeSideBet;
    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(child: StatefulBuilder(
        builder: (context, update) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${game.aiNames[id] ?? id} - Betting',
              style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            const Text('Main bet as a multiple of the table minimum'),
            Wrap(spacing: 8, children: [
              for (final value in [1, 2, 3, 4, 5])
                ChoiceChip(label: Text('${value}x'),
                  selected: multiplier == value,
                  onSelected: (_) => update(() => multiplier = value)),
            ]),
            SwitchListTile(title: const Text('Place side bet when affordable'),
              value: sideBet,
              onChanged: (value) => update(() => sideBet = value)),
            FilledButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Save AI Betting')),
            TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ]),
        ),
      )),
    );
    if (!mounted || save != true) return;
    _run(() => game.configureAiBetting(id,
      mainBetMultiplier: multiplier, placeSideBet: sideBet));
  }

  Future<void> _selectOccupiedSeat(int position) async {
    final game = widget.game;
    if (!game.canManageSeats) return;
    final matches = game.aiSeatPositions.entries.where((entry) => entry.value == position);
    if (matches.isEmpty) return;
    final aiId = matches.single.key;
    final personality = game.aiPersonalities[aiId];
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text('Seat $position'),
            subtitle: Text('${game.aiNames[aiId] ?? 'AI player'}'
              '${personality == null ? '' : ' - ${_personalityName(personality)}'}')),
          ListTile(key: ValueKey('change-ai-personality-$aiId'),
            leading: const Icon(Icons.psychology_outlined),
            title: const Text('Change Personality'),
            onTap: () => Navigator.pop(context, 'personality')),
          ListTile(key: ValueKey('configure-ai-$aiId'),
            leading: const Icon(Icons.tune),
            title: const Text('Configure AI Betting'),
            onTap: () => Navigator.pop(context, 'configure')),
          ListTile(key: ValueKey('remove-ai-$aiId'),
            leading: const Icon(Icons.person_remove_outlined),
            title: const Text('Remove AI'),
            onTap: () => Navigator.pop(context, 'remove')),
          ListTile(key: ValueKey('take-ai-seat-$aiId'),
            leading: const Icon(Icons.event_seat_outlined),
            title: const Text('Take This Seat'),
            subtitle: const Text('Remove AI and move here'),
            onTap: () => Navigator.pop(context, 'take')),
          ListTile(title: const Text('Cancel'),
            onTap: () => Navigator.pop(context)),
        ],
      )),
    );
    if (!mounted || choice == null) return;
    if (choice == 'personality') {
      await _changeAiPersonality(aiId);
    } else if (choice == 'configure') {
      await _configureAi(aiId);
    } else {
      _run(() {
        game.removeAi(aiId);
        if (choice == 'take') _localSeatPosition = position;
      });
    }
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
      child: BlackjackTableScreen(
        view: view,
        viewerId: LocalGameSession.playerId,
        minimumBetUnits: game.minimumBetUnits,
        maximumBetUnits: game.maximumBetUnits,
        activeHandId: game.activeHumanHandId,
        localSeatPosition: _localSeatPosition,
        participantPositions: game.aiSeatPositions,
        participantNames: game.aiNames,
        onEmptySeatTap: game.canManageSeats ? _selectEmptySeat : null,
        onOccupiedSeatTap: game.canManageSeats ? _selectOccupiedSeat : null,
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
    );
  }
}
