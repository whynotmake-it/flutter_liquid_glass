import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const PlaylistName({super.key}) extends StatefulWidget {
  @override
  State<PlaylistName> createState() => _PlaylistNameState();
}

class _PlaylistNameState() extends State<PlaylistName> {
  final _name = TextEditingController(text: 'Late trains');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassTextField(
    controller: _name,
    semanticLabel: 'Playlist name',
    style: const GlassTextFieldStyle(builder: _underlined),
  );

  // #docregion look
  static Widget _underlined(
    BuildContext context,
    GlassTextFieldDetails details,
  ) {
    const role = GlassTextRole.title1;
    final scale = GlassTextScale.of(context, role: role);
    final focused = details.states.contains(WidgetState.focused);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Row(
          children: [
            Expanded(
              child: details.text(
                style: scale.resolve(
                  GlassTheme.textStyleOf(
                    context,
                    role,
                  ).copyWith(color: _ink, fontWeight: FontWeight.w700),
                ),
                scale: scale,
                cursorColor: _ink,
                loupeBuilder: GlassTextLoupe.builder,
              ),
            ),
            ListenableBuilder(
              listenable: details.controller,
              builder: (context, _) =>
                  focused && details.controller.text.isNotEmpty
                  ? GlassClearButton.searchField(
                      onPressed: details.clear,
                      fill: _ink,
                      cross: const Color(0xFF10222B),
                    )
                  : const SizedBox.square(dimension: 20),
            ),
          ],
        ),
        AnimatedFractionallySizedBox(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.centerStart,
          widthFactor: focused ? 1 : 0.15,
          child: const SizedBox(height: 3, child: ColoredBox(color: _ink)),
        ),
      ],
    );
  }

  static const _ink = Color(0xFFFFFFFF);
  // #enddocregion look
}
// #enddocregion

const demo = Demo(
  child: PlaylistName(),
  backdrop: Backdrop.aurora,
  height: 300,
  zoom: 2.4,
);
