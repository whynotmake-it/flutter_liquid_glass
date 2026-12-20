import 'dart:io';

import 'package:apple_liquid_glass/src/foundation/platform.dart';
import 'package:apple_liquid_glass/src/foundation/platform_windows.dart';
import 'package:code_assets/code_assets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../hook/build.dart' as hook;

// What RegGetValueW returns: Win32's ERROR_SUCCESS, ERROR_FILE_NOT_FOUND
// for a value never written, ERROR_ACCESS_DENIED.
const _success = 0;
const _missing = 2;
const _denied = 5;

GlassPlatformSettings _settings({
  int animationsRead = 1,
  int animationsOn = 1,
  int transparencyRead = _success,
  int enableTransparency = 1,
}) => glassWindowsSettings(
  animationsRead: animationsRead,
  animationsOn: animationsOn,
  transparencyRead: transparencyRead,
  enableTransparency: enableTransparency,
);

void main() {
  group('the settings Windows answers', () {
    test('Reduce Motion is on where Animation effects are off, and unknown '
        'where they could not be read', () {
      expect(_settings().reduceMotion, isFalse);
      expect(_settings(animationsOn: 0).reduceMotion, isTrue);
      expect(
        _settings(animationsRead: 0, animationsOn: 0).reduceMotion,
        isNull,
      );
    });

    test('Reduce Transparency is on where Transparency effects are off, off '
        'where the value was never written, and unknown where the read '
        'failed', () {
      expect(_settings().reduceTransparency, isFalse);
      expect(_settings(enableTransparency: 0).reduceTransparency, isTrue);
      expect(
        _settings(
          transparencyRead: _missing,
          enableTransparency: 0,
        ).reduceTransparency,
        isFalse,
      );
      expect(
        _settings(
          transparencyRead: _denied,
          enableTransparency: 0,
        ).reduceTransparency,
        isNull,
      );
    });

    test('say nothing of the settings Windows does not have', () {
      expect(
        _settings(animationsOn: 0, enableTransparency: 0),
        const GlassPlatformSettings(
          reduceMotion: true,
          reduceTransparency: true,
        ),
      );
    });
  });

  test(
    'the hook gives Windows the system library each binding names',
    () async {
      final named = {
        for (final file in Directory('lib/src/foundation').listSync())
          if (file is File && file.path.endsWith('.g.dart'))
            if (RegExp(
                  r"DefaultAsset\('([^']+\.dll)'\)",
                ).firstMatch(file.readAsStringSync())
                case final match?)
              match[1]!,
      };
      expect(named, isNotEmpty);
      await testCodeBuildHook(
        mainMethod: hook.main,
        targetOS: OS.windows,
        targetArchitecture: Architecture.x64,
        check: (input, output) {
          final assets = output.assets.code;
          expect({for (final asset in assets) asset.id}, named);
          for (final asset in assets) {
            expect(
              asset.linkMode,
              DynamicLoadingSystem(Uri.file(asset.id.split('/').last)),
            );
          }
        },
      );
    },
  );
}
