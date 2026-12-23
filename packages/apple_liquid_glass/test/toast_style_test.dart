import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'presentations/support.dart' show motionOnTestClock, toastWindow;

const _page = Key('page');
const _wide = Key('wide');

Widget _app([GlassToastStyle? style]) => WidgetsApp(
  color: const Color(0xFF000000),
  builder: (context, _) => GlassTestScope(
    theme: GlassThemeData(styles: [?style]),
    child: const GlassToaster(child: SizedBox.expand(key: _page)),
  ),
);

void _show(WidgetTester tester, Widget title, {GlassToastStyle? style}) =>
    showGlassToast(
      context: tester.element(find.byKey(_page)),
      duration: null,
      builder: (context, toast) => GlassToast(title: title, style: style),
    );

void main() {
  testWidgets("a toast's icon grows with the text size as its title does", (
    tester,
  ) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    double? icon;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(40 / 17)),
        child: _app(),
      ),
    );
    showGlassToast(
      context: tester.element(find.byKey(_page)),
      duration: null,
      builder: (context, toast) => GlassToast(
        icon: Builder(
          builder: (context) {
            icon = IconTheme.of(context).size;
            return const SizedBox.square(dimension: 1);
          },
        ),
        title: const Text('Copied'),
      ),
    );
    await tester.settleMotion();
    final title = tester.renderObject<RenderParagraph>(find.text('Copied'));
    final drawn = title.textScaler.scale(title.text.style!.fontSize!);
    expect(drawn, greaterThan(GlassTextRole.subheadline.size * 2));
    expect(
      icon,
      moreOrLessEquals(
        const GlassToastMetrics().iconSize *
            drawn /
            GlassTextRole.subheadline.size,
        epsilon: 0.01,
      ),
    );
  });

  testWidgets("the theme's toast metrics round the body, bound its width and "
      'place the stack', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(
      _app(
        const GlassToastStyle(
          metrics: GlassToastMetrics(radius: 12, maxWidth: 300, margin: 20),
        ),
      ),
    );
    _show(tester, const SizedBox(key: _wide, width: double.infinity));
    await tester.settleMotion();
    final toast = find.byType(GlassToast);
    final rect = tester.getRect(toast);
    expect(rect.top, 50 + 20);
    expect(rect.width, 300);
    final body = tester.widget<FlatGlassSurface>(
      find.descendant(of: toast, matching: find.byType(FlatGlassSurface)),
    );
    expect(
      body.details.frame.value.shape,
      const LiquidRoundedSuperellipse(radius: 12),
    );
  });

  testWidgets("a toast's own style tints and rounds its body and leaves the "
      "stack to the theme's metrics", (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(_app());
    _show(
      tester,
      const Text('Copied'),
      style: const GlassToastStyle(
        backgroundColor: Color(0x80FF0000),
        metrics: GlassToastMetrics(radius: 12, margin: 40),
      ),
    );
    await tester.settleMotion();
    final toast = find.byType(GlassToast);
    expect(tester.getRect(toast).top, 50 + const GlassToastMetrics().margin);
    final surface = find.descendant(
      of: toast,
      matching: find.byType(GlassSurface),
    );
    expect(
      tester.widget<GlassSurface>(surface).glass.tint,
      const Color(0x80FF0000),
    );
    final body = tester.widget<FlatGlassSurface>(
      find.descendant(of: toast, matching: find.byType(FlatGlassSurface)),
    );
    expect(
      body.details.frame.value.shape,
      const LiquidRoundedSuperellipse(radius: 12),
    );
  });

  testWidgets("the theme's title style merges before the role resolves: a "
      'bold title draws on the weight axis', (tester) async {
    toastWindow.apply(tester);
    motionOnTestClock(tester);
    await tester.pumpWidget(
      _app(
        const GlassToastStyle(
          titleTextStyle: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
    _show(tester, const Text('Copied'));
    await tester.settleMotion();
    final style = tester
        .renderObject<RenderParagraph>(find.text('Copied'))
        .text
        .style!;
    expect(style.fontWeight, FontWeight.w700);
    expect(
      style.fontVariations
          ?.where((variation) => variation.axis == 'wght')
          .single
          .value,
      700,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
