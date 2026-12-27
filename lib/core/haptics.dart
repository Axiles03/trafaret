import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../state/settings_controller.dart';

/// Haptic feedback that respects the user's setting.
class Haptics {
  Haptics._();

  static bool _enabled(BuildContext context) =>
      context.read<SettingsController>().haptics;

  static void selection(BuildContext context) {
    if (_enabled(context)) HapticFeedback.selectionClick();
  }

  static void light(BuildContext context) {
    if (_enabled(context)) HapticFeedback.lightImpact();
  }

  static void success(BuildContext context) {
    if (_enabled(context)) HapticFeedback.mediumImpact();
  }
}
