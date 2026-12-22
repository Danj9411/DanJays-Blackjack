import 'dart:async';

import 'lan_round_recovery.dart';

/// Drives LAN recovery on the player-host machine, not on clients.
/// A tick never grants approvals or accepts unverified deposits.
class LanRecoveryTicker {
  final LanRoundRecovery recovery;
  final Duration interval;
  final void Function()? afterRoundClosed;
  final bool Function()? settleApproved;
  Timer? _timer;

  LanRecoveryTicker(this.recovery, {
    this.interval = const Duration(seconds: 1),
    this.afterRoundClosed,
    this.settleApproved,
  }) {
    if (interval <= Duration.zero) {
      throw ArgumentError.value(interval, 'interval', 'Must be positive');
    }
  }

  bool get isRunning => _timer?.isActive ?? false;

  /// First enforce deadlines, then settle only if the host recovery controller
  /// already has every required approval. Finally clean up completed rounds.
  void tick() {
    recovery.poll();
    settleApproved?.call();
    final closed = recovery.finishIfReady();
    if (closed != null) {
      afterRoundClosed?.call();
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
