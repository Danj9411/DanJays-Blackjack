import 'package:test/test.dart';
import '../example/round_results.dart';

void main() {
  test('push and lost side bet reconcile to five-dollar loss', () {
    final report = PlayerRoundResults(
      playerName: 'You',
      startingBalanceUnits: 3890,
      endingBalanceUnits: 3870,
      poolContributionsUnits: 0,
      lines: const [
        ResultLine('Main hand', 'PUSH', 80, 80),
        ResultLine('Side bet', 'LOSS', 20, 0),
      ],
    );
    expect(report.wagerNetUnits, -20);
    expect(report.netChangeUnits, -20);
    expect(report.unexplainedUnits, 0);
    expect(report.format(), contains('Main hand: PUSH'));
    expect(report.format(), contains('Side bet: LOSS'));
    expect(report.format(), contains('NET CHANGE: -\$5.00'));
  });

  test('split and double results are independently itemized', () {
    final report = PlayerRoundResults(
      playerName: 'Bot',
      startingBalanceUnits: 400,
      endingBalanceUnits: 420,
      poolContributionsUnits: 4,
      lines: const [
        ResultLine('Split hand 1 (doubled)', 'WIN', 40, 80),
        ResultLine('Split hand 2', 'LOSS', 16, 0),
      ],
    );
    expect(report.wagerNetUnits, 24);
    expect(report.netChangeUnits, 20);
    expect(report.unexplainedUnits, 0);
    expect(report.format(), contains('Shared-pot contributions: \$1.00'));
  });
}
