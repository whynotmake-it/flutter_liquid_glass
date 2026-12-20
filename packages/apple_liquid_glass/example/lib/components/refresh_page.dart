import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/looks/sprout_refresh.dart';
import 'package:apple_liquid_glass_example/widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

/// `GlassSliverRefreshControl` on the bench, which opens a list to pull.
class const RefreshControlPage({super.key}) extends StatefulWidget {
  @override
  State<RefreshControlPage> createState() => _RefreshControlPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassSliverRefreshControl as it ships.'),
  style(
    'Style',
    'GlassRefreshControlStyle: the ticks and the title in your color.',
  ),
  raw(
    'Raw',
    'RawGlassSliverRefreshControl: the pull grows a sprout, which sways '
        'until the refresh ends.',
  ),
}

class _RefreshControlPageState() extends State<RefreshControlPage> {
  static const _mint = Color(0xFF2FB47C);

  var _titled = false;

  Widget _control(_Level level, GlassRefreshCallback onRefresh) =>
      switch (level) {
        _Level.raw => SproutRefreshControl(onRefresh: onRefresh),
        _Level.ios || _Level.style => GlassSliverRefreshControl(
          onRefresh: onRefresh,
          style: level == _Level.style
              ? const GlassRefreshControlStyle(
                  color: _mint,
                  titleTextStyle: TextStyle(color: _mint),
                )
              : null,
          title: _titled ? const Text('Fetching letters') : null,
        ),
      };

  Widget _picture(BuildContext context, _Level level) => switch (level) {
    _Level.ios || _Level.style => GlassActivityIndicator(
      animating: false,
      hidesWhenStopped: false,
      size: GlassActivityIndicatorSize.large,
      style: GlassActivityIndicatorStyle(
        color: level == _Level.style ? _mint : null,
      ),
    ),
    _Level.raw => SizedBox(
      width: 60,
      height: 52,
      child: CustomPaint(painter: SproutPainter()),
    ),
  };

  Widget _build(BuildContext context, _Level level) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 14,
      children: [
        SizedBox(height: 52, child: Center(child: _picture(context, level))),
        GlassButton.prominent(
          onPressed: () => unawaited(
            Navigator.of(context, rootNavigator: true).push(
              GlassPageRoute<void>(
                builder: (context) =>
                    _Letters((onRefresh) => _control(level, onRefresh)),
              ),
            ),
          ),
          child: const Text('Open the letters'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassSliverRefreshControl',
    summary:
        'Ticks that come in with the pull at the top of a list and turn '
        'while it refreshes.',
    levels: _Level.values,
    builder: _build,
    preview: _picture,
    onReset: () => setState(() => _titled = false),
    knobs: [
      BenchToggle(
        'Title',
        semanticLabel: 'Title under the ticks',
        icon: CupertinoIcons.textformat,
        value: _titled,
        onChanged: (on) => setState(() => _titled = on),
      ),
    ],
    notes: const [
      BenchNote(
        'A long pull arms it',
        icon: CupertinoIcons.arrow_down_circle_fill,
        'The ticks come in one by one. A pull of 174 points starts the '
            'refresh, and letting go earlier does not.',
      ),
      BenchNote(
        'It waits for your future',
        icon: CupertinoIcons.hourglass,
        'The control turns until the future onRefresh gives completes, then '
            'folds away. A GlassRefreshController starts and ends it from '
            'code.',
      ),
    ],
  );
}

/// A page of letters to pull down for more: the refresh control needs the
/// page's own scroll view, whose height its pull is measured against.
class const _Letters(final Widget Function(GlassRefreshCallback) control)
    extends StatefulWidget {
  @override
  State<_Letters> createState() => _LettersState();
}

class _LettersState() extends State<_Letters> {
  var _letters = 6;

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _letters++);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(
      title: Text('Letters'),
      previousPageTitle: 'Refresh',
    ),
    child: GlassContentScroll(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          widget.control(_refresh),
          SliverToBoxAdapter(
            child: GlassListSection(
              header: const Text('Pull down to refresh'),
              children: [
                for (var i = _letters; i > 0; i--)
                  GlassListRow(
                    leading: const SettingsIcon(
                      icon: CupertinoIcons.envelope_fill,
                      color: GlassColors.systemBlue,
                    ),
                    title: Text('Letter $i'),
                    subtitle: const Text('A pull of 174 points fetches more'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
