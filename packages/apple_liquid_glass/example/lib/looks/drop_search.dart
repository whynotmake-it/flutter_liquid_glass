import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A search field whose magnifier is a drop of its own. It runs into the
/// field while you type and parts from it once you are done.
///
/// Drawn on `RawGlassSearchField`, whose core edits, selects and clears.
class const DropSearch({
  required final String placeholder,
  required final Color accent,
  final TextEditingController? controller,
  final ValueChanged<String>? onChanged,
  final bool enabled = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSearchField(
    controller: controller,
    onChanged: onChanged,
    enabled: enabled,
    builder: (context, details) =>
        _DropLook(details: details, placeholder: placeholder, accent: accent),
  );
}

class const _DropLook({
  required final GlassSearchFieldDetails details,
  required final String placeholder,
  required final Color accent,
}) extends StatefulWidget {
  @override
  State<_DropLook> createState() => _DropLookState();
}

class _DropLookState() extends State<_DropLook> {
  static const _drop = 44.0;

  late bool _focused = _isFocused;

  bool get _isFocused => widget.details.states.contains(WidgetState.focused);

  @override
  void didUpdateWidget(_DropLook oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isFocused == _focused) return;
    withGlassContainerAnimation(() => _focused = _isFocused);
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    final enabled = !details.states.contains(WidgetState.disabled);
    final label = GlassDynamicColor.resolve(GlassColors.label, context);
    final faint = GlassDynamicColor.resolve(
      GlassColors.secondaryLabel,
      context,
    );
    final scale = GlassTextScale.fixed(context);
    final text = DefaultTextStyle.of(context).style.copyWith(fontSize: 17);
    final clear = details.clear;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: GlassContainer(
        spacing: 10,
        child: Row(
          children: [
            GlassIsland(
              id: 'magnifier',
              glass: Glass.regular(
                tint: _focused ? widget.accent : null,
              ),
              child: SizedBox.square(
                dimension: _drop,
                child: Center(
                  child: GlassSearchIcon(
                    color: _focused ? const Color(0xFFFFFFFF) : label,
                  ),
                ),
              ),
            ),
            SizedBox(width: _focused ? 0 : 14),
            Expanded(
              child: GlassIsland(
                id: 'field',
                child: SizedBox(
                  height: _drop,
                  child: Row(
                    children: [
                      const SizedBox(width: 18),
                      Expanded(
                        child: Stack(
                          alignment: AlignmentDirectional.centerStart,
                          children: [
                            ValueListenableBuilder(
                              valueListenable: details.controller,
                              builder: (context, value, _) => Text(
                                value.text.isEmpty ? widget.placeholder : '',
                                maxLines: 1,
                                textScaler: TextScaler.noScaling,
                                style: text.copyWith(color: faint),
                              ),
                            ),
                            details.text(
                              style: text.copyWith(color: label),
                              cursorColor: widget.accent,
                              scale: scale,
                            ),
                          ],
                        ),
                      ),
                      ValueListenableBuilder(
                        valueListenable: details.controller,
                        builder: (context, value, _) =>
                            value.text.isEmpty || clear == null
                            ? const SizedBox(width: 18)
                            : GlassClearButton.searchField(
                                onPressed: clear,
                                fill: widget.accent,
                                cross: const Color(0xFFFFFFFF),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
