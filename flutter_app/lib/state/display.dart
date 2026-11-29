// Display mode: standard or e-ink — the Flutter counterpart of js/display.js
// and css/eink.css. E-ink = pure black on white, larger text, no animations.
//
// The mode is never picked by the user (UX series kalkal-ustawienia-ux,
// 2026-11-29: "the app detects it and adapts"): the Android side reports known
// e-ink makers (Onyx/Boox, Bigme, …) — Flutter has no `update: slow` media
// query. A choice stored by older builds ('kalkal-display') is dropped, so
// nobody stays stuck in a mode the Settings no longer offer.

import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import 'prefs.dart';

class DisplayMode {
  DisplayMode._();

  /// True while the e-ink look is on. The app root listens to it.
  static final ValueNotifier<bool> eink = ValueNotifier(false);

  static const _channel = MethodChannel('app.sypianski.kalkal/display');

  /// Asks the device — call once at start-up. [detect] replaces the device
  /// query (widget tests have no native side and a platform-channel call
  /// would never complete under fake async).
  static Future<void> init({Future<bool> Function()? detect}) async {
    Prefs.instance.clearLegacyDisplayChoice();
    apply(await (detect ?? _detect)());
  }

  static Future<bool> _detect() async {
    try {
      return await _channel.invokeMethod<bool>('isEink') ?? false;
    } catch (_) {
      return false; // no native side (tests, iOS) → standard
    }
  }

  /// Switches the look; only start-up detection and tests call it.
  @visibleForTesting
  static void apply(bool on) {
    eink.value = on;
    // Every animation, sheet slide and ripple finishes in one frame: each
    // intermediate frame would be a visible panel refresh.
    timeDilation = on ? 0.001 : 1.0;
  }
}
