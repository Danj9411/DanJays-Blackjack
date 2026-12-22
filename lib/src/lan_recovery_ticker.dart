import 'dart:async';

import 'lan_round_recovery.dart';

/// Drives the LAN recovery bridge on the host machine, not on clients.
/// Call stop() when the hosted game closes. A tick never approves a payout.
class LanRecoveryTicker {
  final LanRoundRecovery recovery;
  final Duration interval;
  Timer? _timer;

  LanRecoveryTicker(this.recovery, {this.interval = const Duration(seconds: 1)}) {
    if (interval <= Duration.zero) {
      throw ArgumentError.value(interval, 'interval', 'Must be positive');
    }
  }

  bool get isRunning => _timer?.isActive ?? false;

  /// One deterministic host check; also usable without a real timer in tests.
  void tick() {
    recovery.poll();
    recovery.finishIfReady();
  }

  /// Idempotent: repeated starts do not create extra timers.
  void start() {
    if (isRunning) return;
    tick();
    _timer = Timer.periodic(interval, (_) => tick());
  }

  /// Stop checks when the host shuts down.
  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
