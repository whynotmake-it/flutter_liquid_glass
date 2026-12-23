import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _theme = Color(0xFF123456);

Widget _app(Widget child, {GlassThemeData theme = const GlassThemeData()}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => Directionality(
        textDirection: TextDirection.ltr,
        child: GlassTestScope(
          child: GlassTheme(
            data: theme,
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(width: 402, child: child),
            ),
          ),
        ),
      ),
    );

Widget _row({GlassSwipeActionsStyle? style, Widget? child}) =>
    GlassSwipeActions(
      style: style,
      trailing: [
        GlassSwipeAction(title: 'Delete', destructive: true, onPressed: () {}),
        GlassSwipeAction(title: 'Flag', onPressed: () {}),
      ],
      child: child ?? const GlassListRow(title: Text('Message')),
    );

Color? _revealed(WidgetTester tester) => tester
    .widget<RawGlassSwipeActions>(find.byType(RawGlassSwipeActions))
    .revealColor;

GlassThemeData _revealing(Color color) =>
    GlassThemeData(styles: [GlassSwipeActionsStyle(revealColor: color)]);

void main() {
  testWidgets("a theme's reveal color beats the section's, and a section "
      "shows its page's background where the theme sets none", (tester) async {
    await tester.pumpWidget(_app(GlassListSection(children: [_row()])));
    expect(
      _revealed(tester)?.toARGB32(),
      GlassColors.systemGroupedBackground.color.toARGB32(),
    );
    await tester.pumpWidget(
      _app(
        GlassListSection(layout: GlassListLayout.plain, children: [_row()]),
      ),
    );
    expect(
      _revealed(tester)?.toARGB32(),
      GlassColors.systemBackground.color.toARGB32(),
    );
    await tester.pumpWidget(
      _app(
        GlassListSection(layout: GlassListLayout.plain, children: [_row()]),
        theme: _revealing(_theme),
      ),
    );
    expect(_revealed(tester)?.toARGB32(), _theme.toARGB32());
  });

  testWidgets("a row outside a section shows the theme's reveal color, or "
      'systemGroupedBackground', (tester) async {
    await tester.pumpWidget(_app(_row()));
    expect(
      _revealed(tester)?.toARGB32(),
      GlassColors.systemGroupedBackground.color.toARGB32(),
    );
    await tester.pumpWidget(_app(_row(), theme: _revealing(_theme)));
    expect(_revealed(tester)?.toARGB32(), _theme.toARGB32());
  });

  testWidgets('setting and clearing a theme reveal color keeps the rows of a '
      'section', (tester) async {
    var made = 0;
    Widget app(GlassThemeData theme) => _app(
      GlassListSection(
        children: [
          _row(child: _Made(onInit: () => made++)),
        ],
      ),
      theme: theme,
    );
    await tester.pumpWidget(app(const GlassThemeData()));
    await tester.pumpWidget(app(_revealing(_theme)));
    await tester.pumpWidget(app(const GlassThemeData()));
    expect(made, 1);
  });

  testWidgets("an app's builder that keeps GlassSwipeActionButton lays out "
      'and paints as the default', (tester) async {
    Future<(Rect, Rect, Color)> drawn(GlassSwipeActionsStyle? style) async {
      await tester.pumpWidget(_app(_row(style: style)));
      await tester.drag(
        find.text('Message'),
        const Offset(-200, 0),
        touchSlopX: 0,
      );
      await tester.settleMotion();
      final fill = tester
          .widget<ColoredBox>(
            find
                .ancestor(
                  of: find.text('Delete'),
                  matching: find.byType(ColoredBox),
                )
                .first,
          )
          .color;
      final result = (
        tester.getRect(find.text('Delete')),
        tester.getRect(find.text('Flag')),
        fill,
      );
      await tester.pumpWidget(const SizedBox());
      return result;
    }

    final byDefault = await drawn(null);
    final kept = await drawn(
      GlassSwipeActionsStyle(
        builder: (context, details) => GlassSwipeActionButton(details: details),
      ),
    );
    expect(kept, byDefault);
    final tinted = await drawn(
      const GlassSwipeActionsStyle(destructiveBackgroundColor: _theme),
    );
    expect(tinted.$3.toARGB32(), _theme.toARGB32());
  });
}

class const _Made({required final VoidCallback onInit}) extends StatefulWidget {
  @override
  State<_Made> createState() => _MadeState();
}

class _MadeState() extends State<_Made> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) =>
      const GlassListRow(title: Text('Message'));
}
