import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Controls the device screen while the number is shown full screen:
/// immersive mode, orientation, keep-awake and maximum brightness.
class DisplayService {
  static const _channel = MethodChannel('tj.trafaret/display');

  /// Keeps the screen on and at full brightness (restored when [on] is false).
  Future<void> setPresentationMode(bool on) async {
    if (kIsWeb) {
      // Browsers can keep the screen on, but cannot change brightness.
      try {
        await WakelockPlus.toggle(enable: on);
      } catch (e) {
        debugPrint('Wake lock failed: $e');
      }
      return;
    }
    try {
      await _channel.invokeMethod<void>('setPresentationMode', {'on': on});
    } on MissingPluginException {
      // Not available (tests / unsupported platform) — purely cosmetic.
    } on PlatformException catch (e) {
      debugPrint('setPresentationMode failed: $e');
    }
  }

  Future<void> enterFullscreen({required bool landscape}) async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await setOrientation(landscape: landscape);
    await setPresentationMode(true);
  }

  Future<void> setOrientation({required bool landscape}) {
    return SystemChrome.setPreferredOrientations(
      landscape
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
  }

  Future<void> exitFullscreen() async {
    await setPresentationMode(false);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
  }
}
