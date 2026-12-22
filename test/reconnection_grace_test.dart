import 'package:danjays_blackjack_core/danjays_blackjack_core.dart';
import 'package:test/test.dart';

void main() {
  test('default grace is twice decision timeout and duplicate disconnect does not extend', () {
    var now = DateTime.utc(2026, 1, 1);
    final tracker = ReconnectionGraceTracker(clock: () => now);
    final deadline = tracker.disconnect('p');
    expect(deadline, now.add(const Duration(seconds: 40)));
    now = now.add(const Duration(seconds: 20));
    expect(tracker.disconnect('p'), deadline);
    expect(tracker.isWithinGrace('p'), isTrue);
    now = now.add(const Duration(seconds: 20));
    expect(tracker.isWithinGrace('p'), isFalse);
    expect(tracker.expiredPlayers(), ['p']);
    expect(tracker.reconnect('p'), isFalse);
    expect(tracker.deadlines['p'], deadline);
  });

  test('authenticated caller can clear a live grace window once', () {
    var now = DateTime.utc(2026, 1, 1);
    final tracker = ReconnectionGraceTracker(
        decisionTimeout: const Duration(seconds: 10), clock: () => now);
    tracker.disconnect('p');
    now = now.add(const Duration(seconds: 19));
    expect(tracker.reconnect('p'), isTrue);
    expect(tracker.reconnect('p'), isFalse);
    expect(tracker.deadlines, isEmpty);
  });

  test('invalid grace settings and empty player ID are rejected', () {
    expect(() => ReconnectionGraceTracker(gracePeriod: Duration.zero),
        throwsArgumentError);
    final tracker = ReconnectionGraceTracker();
    expect(() => tracker.disconnect(''), throwsArgumentError);
  });
}
