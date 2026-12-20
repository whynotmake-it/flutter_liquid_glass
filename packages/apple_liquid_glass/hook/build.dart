import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

const _assetName = 'apple_liquid_glass.dylib';

/// The system libraries the Windows bindings call, which Windows loads by
/// name: nothing to build.
const _windowsLibraries = ['user32.dll', 'kernel32.dll', 'advapi32.dll'];

/// GTK 3, which the Linux edit menu calls and Flutter's Linux embedder has
/// loaded already: nothing to build.
const _gtkLibrary = 'libgtk-3.so.0';

/// The root app's user define that builds the read of iOS 27's Liquid Glass
/// slider into the library (src/ios/glass_settings.m), which looks up
/// symbols UIKit does not declare: on unless the app's pubspec sets it to
/// false under `hooks: user_defines: apple_liquid_glass:`.
const _sliderDefine = 'liquid_glass_slider';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    final code = input.config.code;
    if (code.targetOS == OS.linux) {
      output.assets.code.add(
        CodeAsset(
          package: input.packageName,
          name: _gtkLibrary,
          linkMode: DynamicLoadingSystem(Uri.file(_gtkLibrary)),
        ),
      );
      return;
    }
    if (code.targetOS == OS.windows) {
      for (final library in _windowsLibraries) {
        output.assets.code.add(
          CodeAsset(
            package: input.packageName,
            name: library,
            linkMode: DynamicLoadingSystem(Uri.file(library)),
          ),
        );
      }
      return;
    }
    final platform = switch (code.targetOS) {
      OS.iOS => _iOS(code),
      OS.macOS => _macOS(code),
      _ => null,
    };
    if (platform == null) return;
    final slider = input.userDefines[_sliderDefine] ?? true;
    if (slider is! bool) {
      throw FormatException(
        'hooks.user_defines.${input.packageName}.$_sliderDefine must be '
        'true or false, not $slider',
      );
    }
    final architecture = switch (code.targetArchitecture) {
      Architecture.arm64 => 'arm64',
      Architecture.x64 => 'x86_64',
      final other => throw UnsupportedError('No build for $other'),
    };
    final sdk = await _firstLine('xcrun', [
      '--show-sdk-path',
      '--sdk',
      platform.sdk,
    ]);
    final compiler = code.cCompiler?.compiler.toFilePath() ?? 'clang';
    final flags = [
      '-isysroot',
      sdk,
      '-target',
      '$architecture-apple-${platform.target}',
    ];

    final shared = input.packageRoot.resolve('src/');
    final own = shared.resolve('${platform.directory}/');
    final sources = [
      for (final directory in [shared, own])
        for (final entity in Directory.fromUri(directory).listSync())
          if (entity is File && entity.path.endsWith('.m')) entity.path,
    ]..sort();
    final objects = input.outputDirectory.resolve('objects/');
    Directory.fromUri(objects).createSync(recursive: true);
    final built = <String>[];
    for (final source in sources) {
      final object = objects
          .resolve('${source.split('/').last}.o')
          .toFilePath();
      await _run(compiler, [
        ...flags,
        '-x',
        'objective-c',
        '-fobjc-arc',
        '-fpic',
        '-gline-tables-only',
        '-Werror=unguarded-availability-new',
        '-DGLASS_LIQUID_GLASS_SLIDER=${slider ? 1 : 0}',
        '-I',
        shared.toFilePath(),
        '-c',
        source,
        '-o',
        object,
      ]);
      built.add(object);
    }
    final library = input.outputDirectory.resolve(_assetName);
    await _run(compiler, [
      ...flags,
      '-shared',
      if (code.targetOS == OS.iOS) '-Wl,-encryptable',
      for (final framework in platform.frameworks) ...['-framework', framework],
      '-weak_framework',
      'Accessibility',
      ...built,
      '-o',
      library.toFilePath(),
    ]);

    output.dependencies
      ..add(shared)
      ..add(own)
      ..add(shared.resolve('glass_platform.h'))
      ..addAll(sources.map(Uri.file));
    output.assets.code.add(
      CodeAsset(
        package: input.packageName,
        name: _assetName,
        file: library,
        linkMode: DynamicLoadingBundled(),
      ),
    );
  });
}

typedef _Platform = ({
  String sdk,
  String target,
  String directory,
  List<String> frameworks,
});

_Platform _iOS(CodeConfig code) {
  final simulator = code.iOS.targetSdk == IOSSdk.iPhoneSimulator;
  final version = code.iOS.deploymentVersion;
  return (
    sdk: simulator ? 'iphonesimulator' : 'iphoneos',
    target:
        'ios${version.major}.${version.minor}${simulator ? '-simulator' : ''}',
    directory: 'ios',
    frameworks: const ['Foundation', 'QuartzCore', 'UIKit'],
  );
}

_Platform _macOS(CodeConfig code) {
  final version = code.macOS.deploymentVersion;
  return (
    sdk: 'macosx',
    target: 'macos${version.major}.${version.minor}',
    directory: 'macos',
    frameworks: const ['Foundation', 'AppKit'],
  );
}

Future<String> _firstLine(String command, List<String> args) async {
  final result = await Process.run(command, args);
  return (result.stdout as String).trim().split('\n').first;
}

Future<void> _run(String command, List<String> args) async {
  final result = await Process.run(command, args);
  if (result.exitCode != 0) {
    throw ProcessException(
      command,
      args,
      '${result.stdout}\n${result.stderr}',
      result.exitCode,
    );
  }
}
