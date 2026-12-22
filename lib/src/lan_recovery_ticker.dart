import 'dart:async';

import 'lan_round_recovery.dart';

/// Drives the LAN recovery bridge on the host machine, not on clients.
/// Call stop() when the hosted game closes. A tick never approves a payout.
class LanRecoveryTicker {
  final LanRoundRecovery recovery;
  final Duration interval;
  final void Function()? afterRoundClosed;
  Timer? _timer;

  LanRecoveryTicker(this.recovery, {
    this.interval = const Duration(seconds: 1),
    this.afterRoundClosed,
  }) {
    if (interval <= Duration.zero) {
      throw ArgumentError.value(interval, 'interval', 'Must be positive');
    }
  }

  bool get isRunning => _timer?.isActive ?? false;

  /// Only a successfully closed round triggers the next-round callback.
  void tick() {
    recovery.poll();
    final closed = recovery.finishIfReady();
    if (closed != null) afterRoundClosed?.call();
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
