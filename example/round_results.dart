/// Presentation-only accounting for the local interactive playtest.
/// All values are quarter-dollar units; this module never moves funds.
class ResultLine {
  final String label;
  final String outcome;
  final int stakeUnits;
  final int payoutUnits;

  const ResultLine(this.label, this.outcome, this.stakeUnits, this.payoutUnits);

  int get netUnits => payoutUnits - stakeUnits;
}

class PlayerRoundResults {
  final String playerName;
  final int startingBalanceUnits;
  final int endingBalanceUnits;
  final int poolContributionsUnits;
  final List<ResultLine> lines;

  PlayerRoundResults({
    required this.playerName,
    required this.startingBalanceUnits,
    required this.endingBalanceUnits,
    required this.poolContributionsUnits,
    required List<ResultLine> lines,
  }) : lines = List.unmodifiable(lines);

  int get wagerNetUnits => lines.fold(0, (sum, line) => sum + line.netUnits);
  int get netChangeUnits => endingBalanceUnits - startingBalanceUnits;
  int get unexplainedUnits => netChangeUnits - wagerNetUnits + poolContributionsUnits;

  String format() {
    String money(int units) => '\$${(units / 4).toStringAsFixed(2)}';
    String signed(int units) => '${units < 0 ? '-' : '+'}${money(units.abs())}';
    final out = StringBuffer('\n=== $playerName: ROUND RESULTS ===\n');
    for (final line in lines) {
      out.writeln('${line.label}: ${line.outcome}');
      out.writeln('  Wager: ${money(line.stakeUnits)} | Returned: ${money(line.payoutUnits)} | Net: ${signed(line.netUnits)}');
    }
    out.writeln('Wager net: ${signed(wagerNetUnits)}');
    out.writeln('Shared-pot contributions: ${money(poolContributionsUnits)}');
    out.writeln('Starting bankroll: ${money(startingBalanceUnits)}');
    out.writeln('Ending bankroll: ${money(endingBalanceUnits)}');
    out.writeln('NET CHANGE: ${signed(netChangeUnits)}');
    if (unexplainedUnits != 0) {
      out.writeln('Other/unreconciled change: ${signed(unexplainedUnits)}');
    }
    return out.toString();
  }
}
