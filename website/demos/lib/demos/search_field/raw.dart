import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DepartureSearch({super.key}) extends StatelessWidget {
  static const _amber = Color(0xFFFFB800);

  @override
  // #docregion look
  Widget build(BuildContext context) => RawGlassSearchField(
    semanticLabel: 'Station',
    textCapitalization: TextCapitalization.characters,
    builder: (context, details) {
      final scale = GlassTextScale.fixed(context);
      final style = scale.resolve(
        const TextStyle(
          color: _amber,
          fontSize: 24,
          letterSpacing: 6,
          fontWeight: FontWeight.w600,
        ),
      );
      return ColoredBox(
        color: const Color(0xFF14130F),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Text('TO', style: style.copyWith(color: const Color(0x66FFB800))),
              const SizedBox(width: 12),
              Expanded(
                child: details.text(
                  style: style,
                  scale: scale,
                  cursorColor: _amber,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: DepartureSearch(),
  backdrop: Backdrop.city,
  height: 300,
  zoom: 2.4,
);
