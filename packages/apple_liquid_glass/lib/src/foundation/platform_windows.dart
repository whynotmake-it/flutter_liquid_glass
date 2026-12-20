import 'dart:ffi';

import 'package:apple_liquid_glass/src/foundation/advapi32.g.dart';
import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass/src/foundation/user32.g.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

/// `HKEY_CURRENT_USER`, which the headers cast from the 32-bit value
/// `0x80000001` and so sign-extend into a 64-bit handle.
final _currentUser = Pointer<HKEY__>.fromAddress(0xFFFFFFFF80000001);

const _personalize =
    r'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize';

/// The settings of what Windows answered: Reduce Motion where Animation
/// effects are off, and Reduce Transparency where Transparency effects are
/// off.
///
/// [animationsRead] is what `SystemParametersInfoW` returned for
/// `SPI_GETCLIENTAREAANIMATION`, zero where it failed, and [animationsOn]
/// the BOOL it filled. [transparencyRead] is what `RegGetValueW` returned
/// for `EnableTransparency` under the user's `Themes\Personalize` key, and
/// [enableTransparency] the DWORD it filled: a value never written means
/// transparency on. Whatever failed to read is null, as the platform said
/// nothing, and so is every setting Windows does not have.
GlassPlatformSettings glassWindowsSettings({
  required int animationsRead,
  required int animationsOn,
  required int transparencyRead,
  required int enableTransparency,
}) => GlassPlatformSettings(
  reduceMotion: animationsRead == 0 ? null : animationsOn == 0,
  reduceTransparency: switch (transparencyRead) {
    ERROR_SUCCESS => enableTransparency == 0,
    ERROR_FILE_NOT_FOUND => false,
    _ => null,
  },
);

/// Reads the settings through user32.dll and advapi32.dll at each read.
///
/// It never notifies: Windows tells no change of them that Flutter's engine
/// forwards, so [GlassPlatformScope] reads them again when the app resumes.
final class const GlassWindowsSettingsReader() implements GlassSettingsReader {
  /// The reader of the signed-in user's settings.
  this;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  GlassPlatformSettings read() => using((arena) {
    final animationsOn = arena<Int>();
    final animationsRead = SystemParametersInfoW(
      SPI_GETCLIENTAREAANIMATION,
      0,
      animationsOn.cast(),
      0,
    );
    final enableTransparency = arena<UnsignedLong>();
    final size = arena<UnsignedLong>();
    size.value = sizeOf<UnsignedLong>();
    final transparencyRead = RegGetValueW(
      _currentUser,
      _personalize.toNativeUtf16(allocator: arena).cast(),
      'EnableTransparency'.toNativeUtf16(allocator: arena).cast(),
      RRF_RT_REG_DWORD,
      nullptr,
      enableTransparency.cast(),
      size,
    );
    return glassWindowsSettings(
      animationsRead: animationsRead,
      animationsOn: animationsOn.value,
      transparencyRead: transparencyRead,
      enableTransparency: enableTransparency.value,
    );
  });
}
