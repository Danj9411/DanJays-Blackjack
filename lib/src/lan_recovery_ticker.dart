import 'dart:async';

import 'lan_round_recovery.dart';

/// Drives LAN recovery on the player-host machine, not on clients.
/// A tick never grants approvals or accepts unverified deposits.
class LanRecoveryTicker {
  final LanRoundRecovery recovery;
  final Duration interval;
  final void Function()? afterRoundClosed;
  final bool Function()? settleApproved;
  final void Function()? driveAi;
  Timer? _timer;

  LanRecoveryTicker(this.recovery, {
    this.interval = const Duration(seconds: 1),
    this.afterRoundClosed,
    this.settleApproved,
    this.driveAi,
  }) {
    if (interval <= Duration.zero) {
      throw ArgumentError.value(interval, 'interval', 'Must be positive');
    }
  }

  bool get isRunning => _timer?.isActive ?? false;

  /// Enforce deadlines, advance bots, settle approved funding, and clean up.
  void tick() {
    recovery.poll();
    driveAi?.call();
    settleApproved?.call();
    final closed = recovery.finishIfReady();
    if (closed != null) {
      afterRoundClosed?.call();
      driveAi?.call();
    }
  }

  void start() {
    if (isRunning) return;
    tick();
    _timer = Timer.periodic(interval, (_) => tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
