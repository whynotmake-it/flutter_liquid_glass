// The bindings of src/glass_platform.h are generated, and nothing else holds
// them to the header: a header edited without `dart run tool/ffigen.dart`
// leaves Dart calling the old numbers and signatures. This test generates
// them again into build/, in folders that mirror src/ and lib/ so the
// Objective-C file imports the header by the same path, and compares them
// with the package's.
//
// Needs Xcode's iOS SDK, which ffigen parses the header with, and skips
// without it.
@TestOn('mac-os')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/ffigen.dart' as ffigen;
import 'support/host_tools.dart';

const _header = 'src/glass_platform.h';
const _generated = ['lib/src/foundation/platform.g.dart', 'src/platform.g.m'];

void main() {
  test(
    'the bindings are what ffigen generates from the header',
    () async {
      final mirror = Directory('build/platform_bindings').absolute;
      if (mirror.existsSync()) mirror.deleteSync(recursive: true);
      addTearDown(() => mirror.deleteSync(recursive: true));
      final header = File('${mirror.path}/$_header');
      header.parent.createSync(recursive: true);
      File(_header).copySync(header.path);

      await ffigen.generatePlatformBindings(mirror.uri);

      for (final path in _generated) {
        expect(
          File('${mirror.path}/$path').readAsStringSync(),
          File(path).readAsStringSync(),
          reason:
              '$path is not what ffigen generates from $_header. Run '
              '`dart run tool/ffigen.dart` in packages/apple_liquid_glass.',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
    skip: hasIOSSdk ? false : 'no iOS SDK (Xcode) for ffigen to parse with',
  );
}
