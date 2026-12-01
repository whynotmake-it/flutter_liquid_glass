import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// The fragment programs glass draws with, loaded once per asset key and
/// kept for the life of the process.
abstract final class GlassShaderPrograms {
  static final Map<String, ui.FragmentProgram> _programs = {};
  static final Set<String> _failed = {};
  static final Map<String, Future<void>> _pending = {};

  /// Loads the program of [assetKey], once however often it is asked.
  ///
  /// Once the returned future completes, [cached] holds it, unless loading
  /// failed: that is reported through [FlutterError] once, and the program is
  /// not asked for again.
  static Future<void> precacheShader(String assetKey) {
    if (_programs.containsKey(assetKey) || _failed.contains(assetKey)) {
      return Future<void>.value();
    }
    return _pending[assetKey] ??= ui.FragmentProgram.fromAsset(assetKey)
        .then<void>(
          (program) => _programs[assetKey] = program,
          onError: (Object error, StackTrace stackTrace) {
            _failed.add(assetKey);
            FlutterError.reportError(
              FlutterErrorDetails(exception: error, stack: stackTrace),
            );
          },
        )
        .whenComplete(() {
          _pending.remove(assetKey);
        });
  }

  /// Loads the programs of [assetKeys] (see [precacheShader]).
  static Future<void> precacheShaders(List<String> assetKeys) =>
      Future.wait(assetKeys.map(precacheShader));

  /// The program of [assetKey], once it has loaded.
  static ui.FragmentProgram? cached(String assetKey) => _programs[assetKey];
}
