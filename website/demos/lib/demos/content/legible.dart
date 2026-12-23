import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const Labels({super.key}) extends StatelessWidget {
  static const _tints = {
    'Moss': Color(0xFF2F6B3C),
    'Lemon': Color(0xFFFFE066),
    'Plum': Color(0xFF6C3A91),
    'Sky': Color(0xFFBFE3FF),
    'Rust': Color(0xFFB9441F),
    'Sand': Color(0xFFF3E2C0),
  };

  @override
  // #docregion look
  Widget build(BuildContext context) {
    final contentOn = GlassTheme.contentColorOf(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final MapEntry(key: name, value: tint) in _tints.entries)
          GlassSurface(
            glass: Glass.regular(tint: tint),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
              child: Text(
                name,
                style: TextStyle(
                  color: contentOn(tint),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: SizedBox(width: 330, child: Labels()),
  backdrop: Backdrop.dunes,
  height: 300,
  zoom: 1.9,
);
