// Display mode: standard or e-ink — the Flutter counterpart of js/display.js
// and css/eink.css. E-ink = pure black on white, larger text, no animations.
//
// Auto by default: the Android side reports known e-ink makers (Onyx/Boox,
// Bigme, …) — Flutter has no `update: slow` media query. Detection by brand
// misses some readers, so a discreet "E-ink?" entry at the bottom of Settings
// can force a mode: Prefs 'kalkal-display' = 'eink' | 'normal', absent = auto.

import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import 'prefs.dart';

class DisplayMode {
  DisplayMode._();

  /// True while the e-ink look is on. The app root listens to it.
  static final ValueNotifier<bool> eink = ValueNotifier(false);

  /// What the device reported at start-up (shown under "Automatic").
  static bool detected = false;

  static const _channel = MethodChannel('app.sypianski.kalkal/display');

  /// Asks the device and applies the stored choice — call once at start-up.
  /// [detect] replaces the device query (widget tests have no native side and
  /// a platform-channel call would never complete under fake async).
  static Future<void> init({Future<bool> Function()? detect}) async {
    detected = await (detect ?? _detect)();
    final choice = Prefs.instance.displayChoice;
    apply(choice == null ? detected : choice == 'eink');
  }

  /// A pick from Settings: 'eink', 'normal', or null = follow detection.
  static void choose(String? choice) {
    Prefs.instance.displayChoice = choice;
    apply(choice == null ? detected : choice == 'eink');
  }

  static Future<bool> _detect() async {
    try {
      return await _channel.invokeMethod<bool>('isEink') ?? false;
    } catch (_) {
      return false; // no native side (tests, iOS) → standard
    }
  }

  static void apply(bool on) {
    eink.value = on;
    // Every animation, sheet slide and ripple finishes in one frame: each
    // intermediate frame would be a visible panel refresh.
    timeDilation = on ? 0.001 : 1.0;
  }
}
