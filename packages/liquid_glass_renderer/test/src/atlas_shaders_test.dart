import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/src/rendering/atlas_shaders.dart';
import 'package:liquid_glass_renderer/src/rendering/shaders.dart';

import 'shared.dart';

void main() {
  final files = {
    '$geometryBundleName.shaderbundle.json': AtlasShader.bundle,
    for (final shader in AtlasShader.all)
      if (shader.source case final source?) shader.file: source,
  };
  for (final MapEntry(key: path, value: text) in files.entries) {
    test('$path is written from AtlasShader', () {
      expectGeneratedFile(path, text);
    });
  }

  test('no atlas shader reads a texture with implicit derivatives', () {
    // ANGLE marks a loop around such a read [loop] on Direct3D, and
    // d3dcompiler_47 faults on the looks' shape loops under that mark.
    final sources = Directory('lib/assets/shaders/gpu')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.glsl'));
    for (final file in sources) {
      expect(
        file.readAsStringSync(),
        isNot(contains(RegExp(r'\btexture\s*\('))),
        reason: file.path,
      );
    }
  });

  test('every atlas shader has its file', () {
    for (final shader in AtlasShader.all) {
      expect(File(shader.file).existsSync(), isTrue, reason: shader.name);
    }
  });
}
