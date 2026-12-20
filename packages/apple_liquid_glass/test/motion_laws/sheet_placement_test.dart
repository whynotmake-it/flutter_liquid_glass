// Where a sheet stands, on random windows: what holds for every window,
// safe area, size class and keyboard, beside the frames sheet_test reads
// from iOS.
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const _cases = 2000;

void main() {
  test('a floating sheet stands inside its window, a phone never floats, a '
      'window compact in height shows a page sheet full screen', () {
    final random = math.Random(5);
    for (var n = 0; n < _cases; n++) {
      final window = Size(
        320 + random.nextDouble() * 1100,
        320 + random.nextDouble() * 1100,
      );
      double inset() => random.nextBool() ? 0 : random.nextDouble() * 60;
      final padding = EdgeInsets.fromLTRB(inset(), inset(), inset(), inset());
      final regularWidth = random.nextBool();
      final regularHeight = random.nextBool();
      final phone = random.nextBool();
      final form = random.nextBool();
      final keyboard = random.nextBool() ? 0.0 : random.nextDouble() * 500;
      final stance = SheetStance.of(
        window: window,
        padding: padding,
        viewPadding: padding,
        regularWidth: regularWidth,
        regularHeight: regularHeight,
        phone: phone,
        form: form,
        screen: window.longestSide,
        keyboard: keyboard,
      );
      final reason =
          'case $n: $window $padding $regularWidth $regularHeight '
          '$phone $form $keyboard';
      if (phone) {
        expect(
          stance,
          anyOf(isA<EdgeAttachedSheetStance>(), isA<FullScreenSheetStance>()),
          reason: reason,
        );
      }
      if (stance is FormSheetStance) {
        expect(form && regularWidth && regularHeight, isTrue, reason: reason);
      } else if (!regularHeight) {
        expect(stance, isA<FullScreenSheetStance>(), reason: reason);
      }
      final frame = switch (stance) {
        FloatingSheetStance(:final frame) ||
        FormSheetStance(:final frame) => frame,
        EdgeAttachedSheetStance() || FullScreenSheetStance() => null,
      };
      if (frame == null) continue;
      expect(frame.left, greaterThanOrEqualTo(-1e-6), reason: reason);
      expect(
        frame.right,
        lessThanOrEqualTo(window.width + 1e-6),
        reason: reason,
      );
      expect(frame.top, greaterThanOrEqualTo(-1e-6), reason: reason);
      expect(
        frame.bottom,
        lessThanOrEqualTo(window.height + 1e-6),
        reason: reason,
      );
      if (stance is FormSheetStance) {
        final margin = math.max(padding.top, padding.bottom);
        expect(frame.top, greaterThanOrEqualTo(margin - 1e-6), reason: reason);
        final card = SheetStance.formSize(window.longestSide);
        expect(frame.width, lessThanOrEqualTo(card.width + 1e-6));
        expect(frame.height, lessThanOrEqualTo(card.height + 1e-6));
      }
    }
  });

  test('a keyboard only ever raises a form sheet, never past its margin', () {
    final random = math.Random(9);
    for (var n = 0; n < _cases; n++) {
      final window = Size(
        700 + random.nextDouble() * 700,
        700 + random.nextDouble() * 700,
      );
      final padding = EdgeInsets.only(
        top: random.nextDouble() * 40,
        bottom: random.nextDouble() * 30,
      );
      final card = SheetStance.formSize(window.longestSide);
      final rest = SheetStance.formFrame(window, padding, card);
      final raised = SheetStance.formFrame(
        window,
        padding,
        card,
        keyboard: random.nextDouble() * 600,
      );
      expect(raised.top, lessThanOrEqualTo(rest.top + 1e-6));
      expect(
        raised.top,
        greaterThanOrEqualTo(math.max(padding.top, padding.bottom) - 1e-6),
      );
      expect(raised.width, closeTo(rest.width, 1e-6));
      expect(raised.height, closeTo(rest.height, 1e-6));
    }
  });
}
