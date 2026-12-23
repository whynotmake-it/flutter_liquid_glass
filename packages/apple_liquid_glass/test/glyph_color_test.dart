import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/sidebar_glyph.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _icons = IconThemeData(color: Color(0xFFFF0000), opacity: 0.5, size: 22);
const _halfRed = Color.from(alpha: 0.5, red: 1, green: 0, blue: 0);
const _halfBlue = Color.from(alpha: 0.5, red: 0, green: 0, blue: 1);

Future<RenderObject> _paintOf(WidgetTester tester, Widget glyph) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: IconTheme(
        data: _icons,
        child: Center(child: glyph),
      ),
    ),
  );
  return tester.renderObject(
    find.descendant(
      of: find.byWidget(glyph),
      matching: find.byType(CustomPaint),
    ),
  );
}

void main() {
  testWidgets('a glyph drawn in place of an Icon takes the icons color and '
      'opacity', (tester) async {
    expect(
      await _paintOf(tester, const GlassSearchIcon()),
      paints..circle(color: _halfRed),
    );
    expect(
      await _paintOf(tester, const GlassSidebarGlyph()),
      paints..rrect(color: _halfRed),
    );
  });

  testWidgets('a color the glyph is given is drawn at the icons opacity, as '
      'Icon draws it', (tester) async {
    expect(
      await _paintOf(
        tester,
        const GlassSearchIcon(color: Color(0xFF0000FF)),
      ),
      paints..circle(color: _halfBlue),
    );
  });
}
