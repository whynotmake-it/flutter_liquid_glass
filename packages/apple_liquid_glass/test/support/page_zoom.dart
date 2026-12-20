import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Matches what a [Finder] of a navigator paints while a page zooms over the
/// page below: a rect of the iPhone's page, 402 x 874, in the color of [dim],
/// at least [strength] of its alpha.
PaintPattern dimsThePageBelow(Color dim, {double strength = 0}) =>
    paints..something((method, arguments) {
      if (method != #drawRect) return false;
      final color = (arguments[1]! as Paint).color;
      return (arguments[0]! as Rect).size == const Size(402, 874) &&
          color.withValues(alpha: dim.a) == dim &&
          color.a > dim.a * strength;
    });
