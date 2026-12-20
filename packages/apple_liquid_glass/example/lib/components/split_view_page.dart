import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/mini_window.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// A split view on the bench, in the window of a small iPad.
class const SplitViewPage({super.key}) extends StatefulWidget {
  @override
  State<SplitViewPage> createState() => _SplitViewPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'A GlassSplitView of two pages, as it ships.'),
  style(
    'Style',
    'GlassSplitViewStyle: the color of the sidebar, its button and the '
        'divider.',
  ),
  parts(
    'Parts',
    'sidebarButtonBuilder: a button of your own that shows where the sidebar '
        'stands.',
  ),
}

class _SplitViewPageState() extends State<SplitViewPage> {
  var _resizable = true;
  var _half = false;

  void _reset() => setState(() {
    _resizable = true;
    _half = false;
  });

  @override
  Widget build(BuildContext context) => BenchPage<_Level>(
    name: 'GlassSplitView',
    summary:
        'A sidebar beside its content, each column with bars of its own; the '
        'sidebar button slides the sidebar away and back.',
    ground: BenchGround.dunes,
    stageHeight: 292,
    flush: true,
    onReset: _reset,
    levels: _Level.values,
    preview: (context, level) => SizedBox(
      width: 72,
      height: 48,
      child: CustomPaint(
        painter: _ColumnsPicture(
          level,
          GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
        ),
      ),
    ),
    builder: (context, level) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MiniWindow(
        size: const Size(800, 580),
        regularWidth: true,
        home: (context) =>
            _Mail(level: level, resizable: _resizable, half: _half),
      ),
    ),
    knobs: [
      BenchToggle(
        'Resizable',
        icon: CupertinoIcons.arrow_left_right,
        semanticLabel: 'A divider resizes the columns',
        value: _resizable,
        onChanged: (on) => setState(() => _resizable = on),
      ),
      BenchToggle(
        'Half',
        icon: CupertinoIcons.rectangle_split_3x1,
        semanticLabel: 'Half and half',
        value: _half,
        onChanged: (on) => setState(() => _half = on),
      ),
    ],
    notes: const [
      BenchNote(
        'It answers to its room',
        'The stage is an iPad in miniature. On a phone the same view stacks '
            'its columns, with a back button between them.',
        icon: CupertinoIcons.rectangle_on_rectangle,
      ),
    ],
    uses: [
      BenchUse(
        'On the whole screen',
        'The same mail in the window you hold: side by side where there is '
            'room, stacked where there is none.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: Builder(
            builder: (context) => GlassButton.prominent(
              onPressed: () => unawaited(
                Navigator.of(context, rootNavigator: true).push(
                  GlassPageRoute<void>(
                    builder: (_) => _Mail(
                      level: BenchPage.levelOf<_Level>(context),
                      resizable: _resizable,
                      half: _half,
                    ),
                  ),
                ),
              ),
              child: const Text('Open the mail'),
            ),
          ),
        ),
      ),
    ],
  );
}

const _mailboxes = {
  'Inbox': CupertinoIcons.tray_fill,
  'Drafts': CupertinoIcons.doc_fill,
  'Sent': CupertinoIcons.paperplane_fill,
  'Archive': CupertinoIcons.archivebox_fill,
};

/// A mail app on a split view: mailboxes in the sidebar, the letters of
/// the chosen one beside it, and a letter pushed over them in its column.
class const _Mail({
  required final _Level level,
  required final bool resizable,
  required final bool half,
}) extends StatefulWidget {
  @override
  State<_Mail> createState() => _MailState();
}

class _MailState() extends State<_Mail> {
  static const _sand = GlassSplitViewStyle(
    primaryBackgroundColor: GlassDynamicColor.withBrightness(
      color: Color(0xFFFBEFDC),
      darkColor: Color(0xFF2E2416),
    ),
    sidebarButtonStyle: GlassBarItemStyle(
      foregroundColor: WidgetStatePropertyAll(Color(0xFFC77512)),
    ),
    dividerStyle: GlassColumnDividerStyle(
      grabberColor: WidgetStatePropertyAll(Color(0xFFC77512)),
    ),
  );

  final _controller = GlassSplitViewController();
  final _letters = GlobalKey<NavigatorState>();
  var _mailbox = 'Inbox';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _choose(String mailbox) {
    _letters.currentState?.popUntil((route) => route.isFirst);
    setState(() => _mailbox = mailbox);
    _controller.show(GlassSplitViewColumn.secondary);
  }

  @override
  Widget build(BuildContext context) => GlassSplitView(
    controller: _controller,
    style: widget.level == _Level.style ? _sand : null,
    sidebarButtonBuilder: widget.level == _Level.parts
        ? (context, details) => _Drawer(details: details)
        : null,
    resizable: widget.resizable,
    primaryWidth: widget.half
        ? const GlassWidthRange.fraction(0.5, minimum: 220, maximum: 400)
        : const GlassWidthRange(minimum: 220, preferred: 320, maximum: 400),
    minimumSecondaryWidth: widget.half
        ? 220
        : GlassSplitView.defaultMinimumSecondaryWidth,
    primary: GlassPageScaffold(
      navigationBar: const GlassNavigationBar(
        largeTitle: Text('Mailboxes'),
      ),
      child: GlassContentScroll(
        child: ListView(
          children: [
            GlassListSection(
              children: [
                for (final MapEntry(key: name, value: icon)
                    in _mailboxes.entries)
                  GlassListRow(
                    leading: Icon(icon),
                    title: Text(name),
                    accessories: [
                      if (name == _mailbox)
                        const GlassListAccessory.checkmark(),
                    ],
                    onPressed: () => _choose(name),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    secondary: Navigator(
      key: _letters,
      onGenerateRoute: (settings) => GlassPageRoute<void>(
        builder: (context) => _Letters(mailbox: _mailbox),
      ),
    ),
  );
}

class const _Letters({required final String mailbox}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(title: Text(mailbox)),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (var i = 1; i <= 12; i++)
                GlassListRow(
                  title: Text('Letter $i'),
                  subtitle: Text('In $mailbox'),
                  accessories: const [GlassListAccessory.disclosureIndicator()],
                  onPressed: () => Navigator.of(context).push(
                    GlassPageRoute<void>(
                      builder: (context) => GlassPageScaffold(
                        navigationBar: GlassNavigationBar(
                          title: Text('Letter $i'),
                        ),
                        child: const Center(child: Text('Dear reader,')),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// A sidebar button of the app's own: a drawer whose front slides out as the
/// sidebar shows.
class const _Drawer({required final GlassSidebarButtonDetails details})
    extends StatelessWidget {
  static const _orange = Color(0xFFC77512);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: details.semanticLabel,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: details.toggle,
      child: SizedBox(
        width: 56,
        height: 44,
        child: Center(
          child: SizedBox(
            width: 26,
            height: 20,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: _orange, width: 2),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                AnimatedPositionedDirectional(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: details.shown ? 14 : 5,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: _orange,
                      borderRadius: BorderRadius.all(Radius.circular(5)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class const _ColumnsPicture(final _Level level, final Color color)
    extends CustomPainter {
  static const _orange = Color(0xFFC77512);

  @override
  void paint(Canvas canvas, Size size) {
    final window = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(9),
    );
    final side = level == _Level.style ? _orange : color;
    final line = Paint()..color = color.withValues(alpha: 0.7);
    canvas
      ..save()
      ..clipRRect(window)
      ..drawRect(
        Offset.zero & size,
        Paint()..color = color.withValues(alpha: 0.18),
      )
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width * 0.38, size.height),
        Paint()..color = side.withValues(alpha: 0.35),
      );
    for (var y = 17.0; y < size.height - 4; y += 9) {
      canvas
        ..drawRect(Rect.fromLTWH(6, y, size.width * 0.38 - 12, 3), line)
        ..drawRect(
          Rect.fromLTWH(size.width * 0.38 + 7, y, size.width * 0.62 - 14, 3),
          line,
        );
    }
    canvas
      ..drawCircle(
        const Offset(10, 8),
        level == _Level.parts ? 5 : 3.5,
        Paint()..color = level == _Level.ios ? color : _orange,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ColumnsPicture oldDelegate) =>
      level != oldDelegate.level || color != oldDelegate.color;
}
