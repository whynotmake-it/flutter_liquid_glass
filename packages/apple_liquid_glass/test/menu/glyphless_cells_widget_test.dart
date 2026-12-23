import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('with hidden glyphs a small cell shows its 17 point title in '
      '38 points and a medium cell centers its title', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    GlassMenuItem item(String title) => GlassMenuItem(
      title: title,
      icon: const Icon(IconData(0x41), key: Key('glyph')),
      iconVisibility: GlassMenuIconVisibility.hidden,
      onPressed: () {},
    );
    await tester.pumpWidget(
      GlassTestApp(
        home: Center(
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuSection(
                elementSize: GlassMenuElementSize.small,
                children: [item('Share'), item('Delete')],
              ),
              GlassMenuSection(
                elementSize: GlassMenuElementSize.medium,
                children: [item('Copy'), item('Move'), item('Pin')],
              ),
            ],
            builder: (context, controller, child) => GlassButton(
              key: const Key('button'),
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('button')));
    await tester.settleMotion();

    expect(find.byKey(const Key('glyph')), findsNothing);
    final share = tester.renderObject<RenderParagraph>(find.text('Share'));
    expect(
      share.textScaler.scale(share.text.style!.fontSize!),
      closeTo(17, 1e-9),
    );
    expect(share.size.width, 38);
    expect(share.maxLines, 1);
    final copy = tester.renderObject<RenderParagraph>(find.text('Copy'));
    expect(copy.text.style!.fontSize, 12);
    final cell = tester.getRect(
      find
          .ancestor(of: find.text('Copy'), matching: find.byType(Positioned))
          .first,
    );
    expect(
      tester.getCenter(find.text('Copy')).dy,
      closeTo(cell.center.dy, 0.5),
    );
  });

  testWidgets("a medium cell's title is 12 point medium on up to two lines, "
      '74 points wide', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    GlassMenuItem item(String title) => GlassMenuItem(
      title: title,
      icon: const Icon(IconData(0x41)),
      onPressed: () {},
    );
    await tester.pumpWidget(
      GlassTestApp(
        home: Center(
          child: GlassMenuAnchor(
            menuChildren: [
              GlassMenuSection(
                elementSize: GlassMenuElementSize.medium,
                children: [item('Copy'), item('Move'), item('Pin')],
              ),
            ],
            builder: (context, controller, child) => GlassButton(
              key: const Key('button'),
              onPressed: controller.open,
              child: const Text('More'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('button')));
    await tester.settleMotion();
    final copy = tester.renderObject<RenderParagraph>(find.text('Copy'));
    expect(copy.text.style!.fontSize, 12);
    expect(copy.text.style!.fontWeight, FontWeight.w500);
    expect(copy.maxLines, 2);
    expect(copy.constraints.maxWidth, 74);
  });
}
