import 'dart:io';

/// Whether Xcode's iOS SDK is on this host, for a test that builds or parses
/// against it and skips without it.
bool get hasIOSSdk {
  try {
    final sdk = Process.runSync('xcrun', [
      '--sdk',
      'iphoneos',
      '--show-sdk-path',
    ]);
    return sdk.exitCode == 0;
  } on ProcessException {
    return false;
  }
}
