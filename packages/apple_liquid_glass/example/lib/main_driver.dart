import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';

/// The gallery with Flutter Driver's extension on, for a session that
/// drives it from outside: the Dart MCP server reads its widget tree, taps,
/// types, scrolls and takes screenshots through it.
///
/// flutter run -t lib/main_driver.dart --enable-impeller --enable-flutter-gpu
void main() {
  enableFlutterDriverExtension();
  unawaited(precacheGlass(warmUp: true));
  runApp(const GalleryApp());
}
