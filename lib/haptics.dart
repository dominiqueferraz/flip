import 'package:flutter/services.dart';

import 'rules.dart';

/// Choose one pulse for the whole beat, even on multi-ball boards.
Future<void> Function()? beatHaptic(Run before, Run after) {
  if (after.collision != null) return HapticFeedback.heavyImpact;
  if (after.won) return HapticFeedback.successNotification;
  if (after.bounced) return HapticFeedback.mediumImpact;

  for (var i = 0; i < after.balls.length; i++) {
    final ball = after.balls[i], prior = before.balls[i];
    if (ball.direction != prior.direction || ball.docked != prior.docked) {
      return HapticFeedback.lightImpact;
    }
  }
  if (before.direction != after.direction) return HapticFeedback.lightImpact;
  if (before.collected.length != after.collected.length ||
      before.charges != after.charges ||
      before.usedShields.length != after.usedShields.length) {
    return HapticFeedback.selectionClick;
  }
  return null;
}
