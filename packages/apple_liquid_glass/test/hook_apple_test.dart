// hook/build.dart compiles src/ only in an app's iOS or macOS build, which no
// other host test runs: a source that stops compiling, or calls an API newer
// than the app's oldest OS without @available, would first fail an app's
// build. This test runs the hook for an iPhone, the iOS simulator and a Mac
// at Flutter's oldest OS versions, and holds the Liquid Glass slider read to
// the app's choice: the names src/ios/glass_settings.m looks up for it ship
// unless the app's pubspec sets the hook's user define to false.
//
// Needs Xcode's iOS SDK, and skips without it.
@TestOn('mac-os')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:code_assets/code_assets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks/hooks.dart';

import '../hook/build.dart' as hook;
import 'support/host_tools.dart';

/// Flutter's oldest iOS and macOS, as its app templates set them.
final _oldestIOS = AppleVersion(15);
final _oldestMacOS = AppleVersion(12);

const _timeout = Timeout(Duration(minutes: 4));

final Object _skip = hasIOSSdk ? false : 'no iOS SDK (Xcode) to build with';

/// The library the hook built, and its build version load command as
/// `vtool` prints it.
typedef _Built = ({Uint8List bytes, String buildVersion});

Future<_Built> _build(
  OS os, {
  IOSSdk? sdk,
  Map<String, Object?>? defines,
}) async {
  _Built? built;
  await testCodeBuildHook(
    mainMethod: hook.main,
    targetOS: os,
    targetArchitecture: Architecture.arm64,
    targetIOSSdk: sdk,
    iOSDeploymentVersion: os == OS.iOS ? _oldestIOS : null,
    macOSDeploymentVersion: os == OS.macOS ? _oldestMacOS : null,
    userDefines: defines == null
        ? null
        : PackageUserDefines(
            workspacePubspec: PackageUserDefinesSource(
              defines: defines,
              basePath: Directory('example').absolute.uri,
            ),
          ),
    check: (input, output) async {
      final asset = output.assets.code.single;
      expect(asset.linkMode, DynamicLoadingBundled());
      final file = File.fromUri(asset.file!);
      expect(file.existsSync(), isTrue);
      final vtool = await Process.run('xcrun', [
        'vtool',
        '-show-build',
        file.path,
      ]);
      built = (
        bytes: file.readAsBytesSync(),
        buildVersion: vtool.stdout as String,
      );
    },
  );
  return built!;
}

void _expectBuiltFor(_Built built, String platform, AppleVersion oldest) {
  expect(
    RegExp(r'platform (\w+)').firstMatch(built.buildVersion)?[1],
    platform,
  );
  expect(
    RegExp(r'minos ([\d.]+)').firstMatch(built.buildVersion)?[1],
    '${oldest.major}.${oldest.minor}',
  );
}

/// The C strings of src/ios/glass_settings.m's slider block: the names it
/// looks up.
List<String> _sliderNames() {
  final source = File('src/ios/glass_settings.m').readAsStringSync();
  final block = RegExp(
    r'^#if GLASS_LIQUID_GLASS_SLIDER\b(.*?)^#(?:else|endif)',
    multiLine: true,
    dotAll: true,
  ).firstMatch(source);
  expect(
    block,
    isNotNull,
    reason: 'src/ios/glass_settings.m has no #if GLASS_LIQUID_GLASS_SLIDER',
  );
  return [
    for (final literal in RegExp(r'"([^"\n]+)"').allMatches(block![1]!))
      literal[1]!,
  ];
}

void main() {
  group(
    "the hook compiles src/ at Flutter's oldest OS versions, where an API "
    'newer than them must sit behind @available',
    () {
      test('for an iPhone', () async {
        final built = await _build(OS.iOS, sdk: IOSSdk.iPhoneOS);
        _expectBuiltFor(built, 'IOS', _oldestIOS);
      }, timeout: _timeout);

      test('for the iOS simulator', () async {
        final built = await _build(OS.iOS, sdk: IOSSdk.iPhoneSimulator);
        _expectBuiltFor(built, 'IOSSIMULATOR', _oldestIOS);
      }, timeout: _timeout);

      test('for a Mac', () async {
        final built = await _build(OS.macOS);
        _expectBuiltFor(built, 'MACOS', _oldestMacOS);
      }, timeout: _timeout);
    },
    skip: _skip,
  );

  test(
    'the names the Liquid Glass slider read looks up ship in every app but '
    'one whose pubspec opts out',
    () async {
      final names = _sliderNames();
      expect(
        names,
        hasLength(2),
        reason: 'the slider block looks up its getter and its notification',
      );
      final plain = latin1.decode(
        (await _build(OS.iOS, sdk: IOSSdk.iPhoneOS)).bytes,
      );
      final optedOut = latin1.decode(
        (await _build(
          OS.iOS,
          sdk: IOSSdk.iPhoneOS,
          defines: {'liquid_glass_slider': false},
        )).bytes,
      );
      for (final name in names) {
        expect(
          plain.contains(name),
          isTrue,
          reason: 'a library built without user defines lacks $name',
        );
        expect(
          optedOut.contains(name),
          isFalse,
          reason: 'the opted-out library names $name',
        );
      }
    },
    timeout: _timeout,
    skip: _skip,
  );
}
