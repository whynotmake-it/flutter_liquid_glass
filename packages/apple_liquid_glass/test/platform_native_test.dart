import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass/src/foundation/platform.g.dart';
import 'package:apple_liquid_glass/src/foundation/platform_native.dart';
import 'package:flutter_test/flutter_test.dart';

// src/glass_platform.h names each member of its enums after the Dart value
// it stands for: GlassNativeHapticLightImpact for MotionHaptic.lightImpact.
String _nativeName(String nativeEnum, Enum value) =>
    '$nativeEnum${value.name[0].toUpperCase()}${value.name.substring(1)}';

void main() {
  test('each haptic crosses as the native haptic of its name', () {
    for (final haptic in MotionHaptic.values) {
      expect(
        nativeHapticOf(haptic).name,
        _nativeName('GlassNativeHaptic', haptic),
      );
    }
    expect(
      MotionHaptic.values.map(nativeHapticOf).toSet(),
      GlassNativeHaptic.values.toSet(),
    );
  });

  test('each native keyboard phase arrives as the phase of its name', () {
    for (final phase in GlassNativeKeyboardPhase.values) {
      expect(
        _nativeName('GlassNativeKeyboardPhase', keyboardPhaseOf(phase)),
        phase.name,
      );
    }
  });

  test('each side column behaviour crosses as the native one of its name', () {
    for (final behavior in GlassBarColumnBehavior.values) {
      expect(
        nativeBarColumnBehaviorOf(behavior).name,
        _nativeName('GlassNativeBarColumnBehavior', behavior),
      );
    }
    expect(
      GlassBarColumnBehavior.values.map(nativeBarColumnBehaviorOf).toSet(),
      GlassNativeBarColumnBehavior.values.toSet(),
    );
  });
}
