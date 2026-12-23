import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const RouteSearch({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const GlassSearchField(
    semanticLabel: 'Where to',
    style: GlassSearchFieldStyle(builder: _lens),
  );

  // #docregion look
  static Widget _lens(BuildContext context, GlassSearchFieldDetails details) {
    const ink = Color(0xFFFFFFFF);
    const role = GlassTextRole.title3;
    final scale = GlassTextScale.of(context, role: role, max: 1.2);
    final style = scale.resolve(
      GlassTheme.textStyleOf(context, role).copyWith(color: ink),
    );
    return GlassSurface.live(
      frame: details.frame,
      states: details.statesListenable,
      glass: const Glass.clear(),
      child: ListenableBuilder(
        listenable: details.controller,
        builder: (context, text) => Row(
          children: [
            const SizedBox(width: 14),
            const Icon(CupertinoIcons.location_fill, size: 20, color: ink),
            const SizedBox(width: 10),
            Expanded(
              child: Stack(
                children: [
                  if (details.controller.text.isEmpty)
                    Text('Where to?', style: style),
                  text!,
                ],
              ),
            ),
            if (details.controller.text.isNotEmpty)
              GlassClearButton.searchField(
                onPressed: details.clear,
                fill: ink,
                cross: const Color(0xFF5B2A08),
              ),
            const SizedBox(width: 14),
          ],
        ),
        child: details.text(
          style: style,
          scale: scale,
          cursorColor: ink,
          loupeBuilder: GlassTextLoupe.builder,
        ),
      ),
    );
  }
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: RouteSearch(),
  backdrop: Backdrop.dunes,
  height: 300,
  zoom: 2.4,
);
