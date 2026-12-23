import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const NowPlaying({super.key}) extends StatefulWidget {
  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState() extends State<NowPlaying> {
  static const _white = Color(0xFFFFFFFF);
  static const _length = 214.0;
  var _at = 64.0;
  var _volume = 0.6;

  static String _clock(double seconds) {
    final whole = seconds.round();
    return '${whole ~/ 60}:${'${whole % 60}'.padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final bar = GlassSlider.styleFrom(
      activeTrackColor: _white,
      inactiveTrackColor: _white.withValues(alpha: 0.28),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // #docregion look
        GlassSlider(
          value: _at,
          max: _length,
          showsThumb: false,
          style: bar,
          semanticLabel: 'Position',
          semanticFormatterCallback: _clock,
          onChanged: (at) => setState(() => _at = at),
        ),
        // #enddocregion look
        DefaultTextStyle.merge(
          style: const TextStyle(
            color: _white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_clock(_at)),
              Text('-${_clock(_length - _at)}'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassSlider(
          value: _volume,
          showsThumb: false,
          style: bar,
          semanticLabel: 'Volume',
          minimumValueLabel: const Icon(CupertinoIcons.speaker_fill, size: 15),
          maximumValueLabel: const Icon(
            CupertinoIcons.speaker_3_fill,
            size: 15,
          ),
          onChanged: (volume) => setState(() => _volume = volume),
        ),
      ],
    );
  }
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 340, child: NowPlaying()),
  backdrop: Backdrop.city,
  height: 320,
  zoom: 1.9,
);
