import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';

/// An iPhone's portrait window ([GlassTestWindows.iPhone]) without its safe
/// area, for tests whose positions leave the safe area out.
const iPhoneWithoutSafeArea = GlassTestWindow(
  'iPhone portrait, no safe area',
  size: Size(402, 874),
);
