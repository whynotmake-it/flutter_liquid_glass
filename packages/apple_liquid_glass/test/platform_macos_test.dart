// An app's macOS build is the only other caller of src/glass_platform.m,
// src/platform.g.m and src/macos/: `flutter test` on macOS runs
// hook/build.dart and bundles the library it builds, so the bindings of
// lib/src/foundation/platform.g.dart resolve here as they do in an app. Each
// macOS function is called once. The answers depend on this Mac's settings,
// so each is held to the range the readers in platform_native.dart take: a
// shim that loses an export fails its call, one that answers out of range
// its expectation.
@TestOn('mac-os')
library;

import 'package:apple_liquid_glass/src/foundation/platform.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each accessibility setting answers 1 on, 0 off or -1 where macOS '
      'says nothing', () {
    final settings = {
      'glass_reduce_motion': glass_reduce_motion,
      'glass_increase_contrast': glass_increase_contrast,
      'glass_reduce_transparency': glass_reduce_transparency,
      'glass_show_borders': glass_show_borders,
      'glass_prefers_cross_fade': glass_prefers_cross_fade,
      'glass_reduce_highlighting': glass_reduce_highlighting,
      'glass_prefers_reduced_resource_usage':
          glass_prefers_reduced_resource_usage,
    };
    for (final MapEntry(key: name, value: read) in settings.entries) {
      expect(read(), isIn(const [-1, 0, 1]), reason: name);
    }
  });

  test('the Liquid Glass slider answers -1 where macOS says nothing, or a '
      'position from 0 to 1', () {
    final tint = glass_tint_amount();
    expect(tint == -1 || (tint >= 0 && tint <= 1), isTrue, reason: '$tint');
  });

  test('every haptic is readied and played, at full and half intensity, on '
      'the main thread as an app plays them, where AppKit performs them at '
      'once', () {
    expect(glass_is_main_thread(), 1);
    glass_haptic_touch_began();
    for (final haptic in GlassNativeHaptic.values) {
      glass_haptic_prepare(haptic);
      glass_haptic_play(haptic, 1);
      glass_haptic_play(haptic, 0.5);
    }
  });

  test('the settings are observed through a block, which a second call '
      'replaces', () {
    glass_observe_settings(
      ObjCBlock_ffiVoid.listener(() {}, keepIsolateAlive: false),
    );
    glass_observe_settings(
      ObjCBlock_ffiVoid.listener(() {}, keepIsolateAlive: false),
    );
  });
}
