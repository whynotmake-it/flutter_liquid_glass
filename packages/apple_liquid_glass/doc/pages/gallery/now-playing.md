---
title: Now playing
---

# Now playing

A music app in one file. The mini player opens into a full screen by zoom, and the play button takes the color of the artwork.

*Recording: A tap on the mini player opens it into a full screen filled by the artwork, with clear glass buttons over it. A finger drags the position bar, the next track changes the artwork and the color of the play button, and a drag down shrinks the page back into the mini player, where a tap pauses it.*

```dart
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const Track(
  final String title,
  final String artist,
  final Photo art,
  final Color tint,
  final int seconds,
) {}

/// What plays. The seconds are a notifier of their own, so a second that
/// passes rebuilds a slider and two labels, and no page.
class Player() extends ChangeNotifier {
  static const queue = [
    Track('Neon Rain', 'Halogen', Photo.city, Color(0xFFD6277F), 214),
    Track('Ranunculus', 'Ida Fields', Photo.bloom, Color(0xFFE8731A), 187),
    Track('Cold Lake', 'North Pass', Photo.alpine, Color(0xFF1F9C94), 252),
    Track('Slow Dune', 'Erg', Photo.dunes, Color(0xFFB86A1E), 305),
    Track('Tidewater', 'The Coves', Photo.coast, Color(0xFF1583A8), 231),
    Track('Kp 7', 'Magnetic', Photo.aurora, Color(0xFF2FA84F), 276),
  ];

  final seconds = ValueNotifier<double>(64);
  late final _clock = Timer.periodic(const Duration(seconds: 1), (_) {
    if (!playing || held) return;
    seconds.value < track.seconds - 1 ? seconds.value += 1 : skip(1);
  });

  var _index = 0;
  bool playing = true;

  /// Whether a finger holds the scrubber, which stops the clock.
  bool held = false;

  Track get track => queue[_index];
  IconData get icon =>
      playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill;

  void start() => _clock;

  void play(Track track) {
    _index = queue.indexOf(track);
    seconds.value = 0;
    playing = true;
    notifyListeners();
  }

  void skip(int by) => play(queue[(_index + by) % queue.length]);

  void toggle() {
    playing = !playing;
    notifyListeners();
  }

  @override
  void dispose() {
    _clock.cancel();
    seconds.dispose();
    super.dispose();
  }
}

class const MusicApp({super.key}) extends StatefulWidget {
  @override
  State<MusicApp> createState() => _MusicAppState();
}

class _MusicAppState() extends State<MusicApp> {
  final _player = Player()..start();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Listen now')),
    toolbar: PreferredSize(
      preferredSize: const Size.fromHeight(76),
      child: MiniPlayer(_player),
    ),
    child: GlassContentScroll(
      child: Builder(
        builder: (context) => GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 0.79,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          padding: MediaQuery.paddingOf(
            context,
          ).add(const EdgeInsets.symmetric(horizontal: 16)),
          children: [
            for (final track in Player.queue)
              GestureDetector(
                onTap: () => _player.play(track),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Art(track.art, radius: 14)),
                    const SizedBox(height: 7),
                    Names(track),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class const MiniPlayer(final Player player, {super.key})
    extends StatefulWidget {
  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState() extends State<MiniPlayer> {
  final _source = MotionSource();

  void _open() => unawaited(
    Navigator.of(context).push(
      GlassPageRoute<void>(
        source: _source,
        title: 'Now playing',
        builder: (context) => PlayerPage(widget.player),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
    child: GlassZoomSource(
      source: _source,
      child: ListenableBuilder(
        listenable: widget.player,
        builder: (context, _) => RawGlassButton(
          onPressed: _open,
          semanticLabel: 'Now playing',
          builder: (context, details) => GlassSurface.live(
            frame: details.body,
            states: details.statesListenable,
            glass: Glass.regular(
              tint: widget.player.track.tint.withValues(alpha: 0.3),
            ),
            child: details.label,
          ),
          child: _row(widget.player.track),
        ),
      ),
    ),
  );

  Widget _row(Track track) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Row(
      spacing: 10,
      children: [
        SizedBox.square(dimension: 38, child: Art(track.art)),
        Expanded(child: Names(track)),
        GlassButton.plain(
          onPressed: widget.player.toggle,
          semanticLabel: widget.player.playing ? 'Pause' : 'Play',
          style: GlassButton.styleFrom(foregroundColor: GlassColors.label),
          child: Icon(widget.player.icon),
        ),
      ],
    ),
  );
}

class const PlayerPage(final Player player, {super.key})
    extends StatelessWidget {
  static const _white = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) => TweenAnimationBuilder(
      tween: ColorTween(end: player.track.tint),
      duration: const Duration(milliseconds: 600),
      builder: (context, tint, page) => GlassTheme(
        data: GlassThemeData(
          primaryColor: tint,
          primaryContrastingColor: _white,
        ),
        child: page!,
      ),
      child: GlassTraitsOverride(
        data: const GlassTraitsOverrideData(brightness: Brightness.dark),
        child: _page(player.track),
      ),
    ),
  );

  Widget _page(Track track) => Stack(
    fit: StackFit.expand,
    children: [
      ColoredBox(
        color: const Color(0xFF000000),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: SizedBox.expand(
            key: ValueKey(track),
            child: Image(image: track.art.image, fit: BoxFit.cover),
          ),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0, -0.25),
            end: Alignment(0, 0.5),
            colors: [Color(0x00000000), Color(0xBF000000)],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 36),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 26,
          children: [
            Row(
              children: [
                Expanded(child: Names(track, large: true)),
                _button(CupertinoIcons.star, 'Favorite'),
              ],
            ),
            Scrubber(player),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _button(
                  CupertinoIcons.backward_fill,
                  'Previous',
                  size: 64,
                  onPressed: () => player.skip(-1),
                ),
                GlassButton.prominent(
                  onPressed: player.toggle,
                  semanticLabel: player.playing ? 'Pause' : 'Play',
                  style: GlassButton.styleFrom(
                    minimumSize: const Size.square(88),
                    iconSize: 40,
                  ),
                  child: Icon(player.icon),
                ),
                _button(
                  CupertinoIcons.forward_fill,
                  'Next',
                  size: 64,
                  onPressed: () => player.skip(1),
                ),
              ],
            ),
            const Volume(),
          ],
        ),
      ),
    ],
  );

  Widget _button(
    IconData icon,
    String label, {
    double size = 40,
    VoidCallback? onPressed,
  }) => GlassButton.clear(
    onPressed: onPressed ?? () {},
    semanticLabel: label,
    style: GlassButton.styleFrom(
      minimumSize: Size.square(size),
      iconSize: size * 0.44,
      padding: EdgeInsets.zero,
    ),
    child: Icon(icon),
  );
}

class const Scrubber(final Player player, {super.key}) extends StatelessWidget {
  static String _clock(num seconds) =>
      '${seconds ~/ 60}:${'${seconds.floor() % 60}'.padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: player.seconds,
    builder: (context, at, _) => Column(
      children: [
        GlassSlider(
          value: at,
          max: player.track.seconds.toDouble(),
          showsThumb: false,
          semanticLabel: 'Position',
          semanticFormatterCallback: _clock,
          style: bar,
          onChangeStart: (_) => player.held = true,
          onChanged: (to) => player.seconds.value = to,
          onChangeEnd: (_) => player.held = false,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_clock(at), style: _digits),
            Text('-${_clock(player.track.seconds - at)}', style: _digits),
          ],
        ),
      ],
    ),
  );

  static final bar = GlassSlider.styleFrom(
    activeTrackColor: const Color(0xEBFFFFFF),
    inactiveTrackColor: const Color(0x40FFFFFF),
  );
  static const _digits = TextStyle(
    color: Color(0xB3FFFFFF),
    fontSize: 12,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

class const Volume({super.key}) extends StatefulWidget {
  @override
  State<Volume> createState() => _VolumeState();
}

class _VolumeState() extends State<Volume> {
  var _volume = 0.55;

  @override
  Widget build(BuildContext context) => GlassSlider(
    value: _volume,
    showsThumb: false,
    semanticLabel: 'Volume',
    style: Scrubber.bar,
    minimumValueLabel: const Icon(CupertinoIcons.speaker_fill, size: 15),
    maximumValueLabel: const Icon(CupertinoIcons.speaker_3_fill, size: 15),
    onChanged: (volume) => setState(() => _volume = volume),
  );
}

class const Art(final Photo photo, {final double radius = 9, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox.expand(
      child: Image(image: photo.image, fit: BoxFit.cover),
    ),
  );
}

class const Names(final Track track, {final bool large = false, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: GlassDynamicColor.resolve(GlassColors.label, context),
          fontSize: large ? 24 : 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      Text(
        track.artist,
        style: TextStyle(
          color: GlassDynamicColor.resolve(GlassColors.secondaryLabel, context),
          fontSize: large ? 18 : 13,
        ),
      ),
    ],
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

This is the whole app but for its pictures: `Photo` holds this site's, so give
`Track.art` an `ImageProvider` of your own. Open `MusicApp` as a page of an app that has a
`GlassScope` above its navigator, as in [Your first app](guide/first-app): without one, glass
draws flat.

## How it is built

### The page grows out of the bar

A `GlassZoomSource` marks the widget a page comes from, and a `GlassPageRoute` with the same
`MotionSource` zooms out of it. The way back comes with it: a drag down, a drag from the leading edge
or a pinch shrinks the page under the finger.

`website/demos/lib/demos/apps/now_playing.dart`

```dart
class const MiniPlayer(final Player player, {super.key})
    extends StatefulWidget {
  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState() extends State<MiniPlayer> {
  final _source = MotionSource();

  void _open() => unawaited(
    Navigator.of(context).push(
      GlassPageRoute<void>(
        source: _source,
        title: 'Now playing',
        builder: (context) => PlayerPage(widget.player),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
    child: GlassZoomSource(
      source: _source,
      child: ListenableBuilder(
        listenable: widget.player,
        builder: (context, _) => RawGlassButton(
          onPressed: _open,
          semanticLabel: 'Now playing',
          builder: (context, details) => GlassSurface.live(
            frame: details.body,
            states: details.statesListenable,
            glass: Glass.regular(
              tint: widget.player.track.tint.withValues(alpha: 0.3),
            ),
            child: details.label,
          ),
          child: _row(widget.player.track),
        ),
      ),
    ),
  );
```

The bar is a `RawGlassButton`, because it needs a body no `GlassButton` has: as wide as the page and
tinted by the track. `details.body` is the shape a press moves, so with `GlassSurface.live` the bar
lifts and stretches under a finger as a stock button does. The pause button on it takes its own taps.

It stands in the `toolbar` of a `GlassPageScaffold`, inside a `PreferredSize`, so the albums scroll
under it and the last row ends clear of it.

### One color for the whole page

The play button is never told its color. A `GlassButton.prominent` fills its glass with the theme's
`primaryColor`, and a `TweenAnimationBuilder` moves that one when the track changes:

`website/demos/lib/demos/apps/now_playing.dart`

```dart
@override
Widget build(BuildContext context) => ListenableBuilder(
  listenable: player,
  builder: (context, _) => TweenAnimationBuilder(
    tween: ColorTween(end: player.track.tint),
    duration: const Duration(milliseconds: 600),
    builder: (context, tint, page) => GlassTheme(
      data: GlassThemeData(
        primaryColor: tint,
        primaryContrastingColor: _white,
      ),
      child: page!,
    ),
    child: GlassTraitsOverride(
      data: const GlassTraitsOverrideData(brightness: Brightness.dark),
      child: _page(player.track),
    ),
  ),
);
```

`GlassTraitsOverride` keeps the page dark in a light app, so its labels and its glass suit the
darkened artwork behind them.

### The artwork is what the glass bends

The small buttons are `GlassButton.clear`, which shows the picture under it and bends it at the rim.
Clear glass adds little contrast of its own, so a gradient darkens the picture under the labels:

`website/demos/lib/demos/apps/now_playing.dart`

```dart
ColoredBox(
  color: const Color(0xFF000000),
  child: AnimatedSwitcher(
    duration: const Duration(milliseconds: 600),
    child: SizedBox.expand(
      key: ValueKey(track),
      child: Image(image: track.art.image, fit: BoxFit.cover),
    ),
  ),
),
const DecoratedBox(
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment(0, -0.25),
      end: Alignment(0, 0.5),
      colors: [Color(0x00000000), Color(0xBF000000)],
    ),
  ),
),
```

The black under the `AnimatedSwitcher` keeps the page opaque: while one picture fades into the next,
both are see-through.

### A second that passes rebuilds one bar

`Player` tells its listeners about a new track and keeps the seconds in a `ValueNotifier` apart. The
clock and the scrubber write only that, so the artwork and the buttons stay as they are while the
position moves:

`website/demos/lib/demos/apps/now_playing.dart`

```dart
class const Scrubber(final Player player, {super.key}) extends StatelessWidget {
  static String _clock(num seconds) =>
      '${seconds ~/ 60}:${'${seconds.floor() % 60}'.padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: player.seconds,
    builder: (context, at, _) => Column(
      children: [
        GlassSlider(
          value: at,
          max: player.track.seconds.toDouble(),
          showsThumb: false,
          semanticLabel: 'Position',
          semanticFormatterCallback: _clock,
          style: bar,
          onChangeStart: (_) => player.held = true,
          onChanged: (to) => player.seconds.value = to,
          onChangeEnd: (_) => player.held = false,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_clock(at), style: _digits),
            Text('-${_clock(player.track.seconds - at)}', style: _digits),
          ],
        ),
      ],
    ),
  );

  static final bar = GlassSlider.styleFrom(
    activeTrackColor: const Color(0xEBFFFFFF),
    inactiveTrackColor: const Color(0x40FFFFFF),
  );
  static const _digits = TextStyle(
    color: Color(0xB3FFFFFF),
    fontSize: 12,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
```

With `GlassSlider.showsThumb` false the slider takes a finger anywhere on its track and the track
grows under it. `held` stops the clock while a finger is down, or a second that passes would pull the
bar out from under it.

## Take it further

- Put the albums in a `GlassTabScaffold` and the row of the mini player in its `bottomAccessory`: the
  scaffold draws the glass for it, above the tab bar.
- Take the tint from the picture: average the pixels of a small copy of it once, when a track loads.
- Give each album a menu on a long press with a `GlassContextMenu`.

The widgets of this page: [page transitions](widgets/page-route),
[raw controls](widgets/raw), [slider](widgets/slider), [button](widgets/button),
[page scaffold](widgets/page-scaffold) and the [theme](guide/theme).
