import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Matches an action that fails as the kit fails: a [FlutterError] whose
/// message starts with [start], so another failure on its way does not pass.
Matcher throwsGlassFailure(String start) => throwsA(
  isA<FlutterError>().having(
    (error) => error.message,
    'message',
    startsWith(start),
  ),
);
