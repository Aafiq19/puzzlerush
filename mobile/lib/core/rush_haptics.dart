import 'package:flutter/services.dart';

import '../state/profile_controller.dart';

abstract final class RushHaptics {
  static Future<void> light(ProfileController profile) async {
    if (!profile.stats.hapticsEnabled) {
      return;
    }
    await HapticFeedback.selectionClick();
  }
}
