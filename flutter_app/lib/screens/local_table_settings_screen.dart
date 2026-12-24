import 'package:material_ui/material_ui.dart';

import '../local/local_table_settings.dart';
import '../theme/casino_theme.dart';

/// Configure future local sessions. Changes are applied only on Save.
class LocalTableSettingsScreen extends StatefulWidget {
  const LocalTableSettingsScreen({super.key});

  @override
  State<LocalTableSettingsScreen> createState() => _LocalTableSettingsScreenState();
}

class _LocalTableSettingsScreenState extends State<LocalTableSettingsScreen> {
  late final TextEditingController _minimum;
  late final TextEditingController _maximum;
  late final TextEditingController _sideMinimum;
  late final TextEditingController _sideMaximum;
  late int _chipUnits;
  late int _decks;
  late bool _soft17;
  late bool _sideBets;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final settings = LocalTablePreferences.current;
    _minimum = TextEditingController(text: _money(settings.minimumBetUnits));
    _maximum = TextEditingController(text: settings.maximumBetUnits == null
        ? '' : _money(settings.maximumBetUnits!));
    _sideMinimum = TextEditingController(text: _money(settings.sideMinimumBetUnits));
    _sideMaximum = TextEditingController(text: settings.sideMaximumBetUnits == null
        ? '' : _money(settings.sideMaximumBetUnits!));
    _chipUnits = settings.smallestChipUnits;
    _decks = settings.decks;
    _soft17 = settings.dealerHitsSoft17;
    _sideBets = settings.sideBetsEnabled;
  }

  static String _money(int units) => (units / 4).toStringAsFixed(2);

  static int? _units(String value) {
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(value.trim());
    if (match == null) return null;
    final dollars = int.tryParse(match.group(1)!);
    final cents = int.tryParse((match.group(2) ?? '').padRight(2, '0'));
    if (dollars == null || dollars > 1000000 || cents == null || cents % 25 != 0) {
      return null;
    }
    return dollars * 4 + cents ~/ 25;
  }

  Future<void> _save() async {
    if (_saving) return;
    final minimum = _units(_minimum.text);
    final maximum = _maximum.text.trim().isEmpty ? null : _units(_maximum.text);
    final sideMinimum = _units(_sideMinimum.text);
    final sideMaximum = _sideMaximum.text.trim().isEmpty
        ? null : _units(_sideMaximum.text);
    if (minimum == null ||
        (_maximum.text.trim().isNotEmpty && maximum == null) ||
        sideMinimum == null ||
        (_sideMaximum.text.trim().isNotEmpty && sideMaximum == null)) {
      setState(() => _error = 'Enter dollar amounts in \$0.25 increments.');
      return;
    }
    final settings = LocalTableSettings(
      minimumBetUnits: minimum,
      maximumBetUnits: maximum,
      sideMinimumBetUnits: sideMinimum,
      sideMaximumBetUnits: sideMaximum,
      smallestChipUnits: _chipUnits,
      decks: _decks,
      dealerHitsSoft17: _soft17,
      sideBetsEnabled: _sideBets,
    );
    try {
      settings.validate();
    } on ArgumentError catch (error) {
      setState(() => _error = error.message.toString());
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await LocalTablePreferences.save(settings);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save settings. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _minimum.dispose();
    _maximum.dispose();
    _sideMinimum.dispose();
    _sideMaximum.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = CasinoPalette.classicGreen.accent;
    return Scaffold(
      backgroundColor: CasinoPalette.classicGreen.tableBackground,
      appBar: AppBar(title: const Text('Local Table Settings')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Table Rules', style: TextStyle(fontSize: 24, color: gold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _minimum,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Minimum bet (dollars)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _maximum,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Maximum bet (dollars)',
                      helperText: 'Leave blank for no table maximum',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _chipUnits,
                    decoration: const InputDecoration(labelText: 'Smallest chip'),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('\$0.25')),
                      DropdownMenuItem(value: 2, child: Text('\$0.50')),
                      DropdownMenuItem(value: 4, child: Text('\$1.00')),
                      DropdownMenuItem(value: 20, child: Text('\$5.00')),
                    ],
                    onChanged: (value) { if (value != null) setState(() => _chipUnits = value); },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _decks,
                    decoration: const InputDecoration(labelText: 'Number of decks'),
                    items: [
                      for (final count in [1, 2, 4, 6, 8])
                        DropdownMenuItem(value: count, child: Text('$count')),
                    ],
                    onChanged: (value) { if (value != null) setState(() => _decks = value); },
                  ),
                  SwitchListTile(
                    title: const Text('Dealer hits soft 17'),
                    value: _soft17,
                    onChanged: (value) => setState(() => _soft17 = value),
                  ),
                  SwitchListTile(
                    title: const Text('Enable Side Bets'),
                    subtitle: const Text('Allow players and AI to place side wagers.'),
                    value: _sideBets,
                    onChanged: (value) => setState(() => _sideBets = value),
                  ),
                  if (_sideBets) ...[
                    const SizedBox(height: 8),
                    Text('Side Bet Limits', style: TextStyle(fontSize: 20, color: gold)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _sideMinimum,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Side bet minimum (dollars)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _sideMaximum,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Side bet maximum (dollars)',
                        helperText: 'Leave blank for no side-bet maximum',
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text('Settings apply to new local games only and are saved on this device.'),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: Color(0xFFFFB4AB))),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: const Color(0xFF24170C),
                    ),
                    child: Text(_saving ? 'Saving...' : 'Save Settings'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
