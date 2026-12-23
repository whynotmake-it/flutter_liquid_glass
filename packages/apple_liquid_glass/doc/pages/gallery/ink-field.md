---
title: Ink field
---

# Ink field

A text field on a line of ink that runs out from its middle on focus, while the label climbs out of the way.

*Recording: Two fields on thin lines. Focus on the first draws a green line from its middle to both ends as its label shrinks and climbs above the typed name. The second field does the same.*

A form with no boxes. The label starts where the text will go, so it has to leave the moment you
begin, and it stays up for as long as there is something under it.

A text field is the last control to write from scratch. Selection, handles, the system's edit menu,
autofill and input methods all come with `RawGlassTextField`, which hands its builder a function
that places the text. The rest of the look is decoration around that one call:

```dart
details.text(
  style: const TextStyle(fontSize: 20),
  cursorColor: accent,
  scale: GlassTextScale.of(context),
)
```

Pass it a `loupeBuilder` as well if you want a loupe under a long press. This look goes without one.

`InkField` isn't in the package. Copy it from the file at the end of this page, and give your copy a
`controller` or an `onChanged` to hand on to `RawGlassTextField`. The file has neither, so nothing
outside the field hears what is typed.

## Worth taking

**Aim both springs in one place.** The builder runs when the field's states change, the focus among
them, and that lands in `didUpdateWidget`. Both targets are set there in one `withSpring`. Setting a
target to what it already was does nothing, so there is no need to compare first:

```dart
withSpring(Spring.snappy, () {
  line.target = focused ? 1 : 0;
  label.target = climbs ? 1 : 0;
});
```

New text alone doesn't run the builder. If your app fills or clears the field while it is out of
focus, listen to `details.controller` too, or the label stays where it was.

**Draw the line from its middle.** A `foregroundPainter` repaints on the value and grows the ink
both ways, which also makes it the same in either reading direction:

```dart
final reach = middle * line.value.clamp(0.0, 1.0);
canvas.drawLine(Offset(middle - reach, y), Offset(middle + reach, y), ink);
```

**Say the label once.** The field carries it as its `semanticLabel`. The one that climbs is wrapped
in `ExcludeSemantics`, or a screen reader would read it a second time.

`example/lib/looks/ink_field.dart`

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

/// A text field on a line of ink: the line runs out from its middle as the
/// field takes the focus, and the label climbs out of the way of the text.
///
/// Drawn on `RawGlassTextField`, whose core edits, selects and shows the
/// loupe and the system's edit menu.
class const InkField({
  required final String label,
  required final Color accent,
  final bool enabled = true,
  final bool readOnly = false,
  final int? maxLength,
  final TextAlign textAlign = TextAlign.start,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassTextField(
    enabled: enabled,
    readOnly: readOnly,
    maxLength: maxLength,
    textAlign: textAlign,
    semanticLabel: label,
    builder: (context, details) =>
        _InkLook(details: details, label: label, accent: accent),
  );
}

class const _InkLook({
  required final GlassTextFieldDetails details,
  required final String label,
  required final Color accent,
}) extends StatefulWidget {
  @override
  State<_InkLook> createState() => _InkLookState();
}

class _InkLookState() extends State<_InkLook> {
  late final _line = MotionValue<double>(_focused ? 1 : 0);
  late final _label = MotionValue<double>(_climbs ? 1 : 0);

  bool get _focused => widget.details.states.contains(WidgetState.focused);

  bool get _climbs => _focused || widget.details.controller.text.isNotEmpty;

  @override
  void didUpdateWidget(_InkLook oldWidget) {
    super.didUpdateWidget(oldWidget);
    withSpring(Spring.snappy, () {
      _line.target = _focused ? 1 : 0;
      _label.target = _climbs ? 1 : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    final side = details.textAlign == TextAlign.center
        ? Alignment.center
        : AlignmentDirectional.centerStart.resolve(Directionality.of(context));
    final ink = GlassDynamicColor.resolve(GlassColors.label, context);
    final faint = GlassDynamicColor.resolve(
      GlassColors.secondaryLabel,
      context,
    );
    return Opacity(
      opacity: details.states.contains(WidgetState.disabled) ? 0.4 : 1,
      child: CustomPaint(
        foregroundPainter: _InkPainter(_line, widget.accent, faint),
        child: Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 10),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: _label,
                    builder: (context, child) {
                      final climbed = _label.value.clamp(0.0, 1.0);
                      return Transform.translate(
                        offset: Offset(0, -24 * climbed),
                        child: Transform.scale(
                          scale: 1 - 0.28 * climbed,
                          alignment: side,
                          child: Align(
                            alignment: side,
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              style: TextStyle(
                                color: Color.lerp(
                                  faint,
                                  widget.accent,
                                  climbed,
                                ),
                                fontSize: 20,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              details.text(
                style: DefaultTextStyle.of(
                  context,
                ).style.copyWith(color: ink, fontSize: 20),
                cursorColor: widget.accent,
                scale: GlassTextScale.of(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InkPainter(
  final MotionValue<double> line,
  final Color accent,
  final Color rest,
) extends CustomPainter {
  this : super(repaint: line);

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 1;
    final middle = size.width / 2;
    final reach = middle * line.value.clamp(0.0, 1.0);
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = rest.withValues(alpha: 0.4)
        ..strokeWidth = 1,
    );
    if (reach < 0.5) return;
    canvas.drawLine(
      Offset(middle - reach, y),
      Offset(middle + reach, y),
      Paint()
        ..color = accent
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_InkPainter oldDelegate) =>
      line != oldDelegate.line ||
      accent != oldDelegate.accent ||
      rest != oldDelegate.rest;
}
```

See also: [Text field](widgets/text-field), [Raw controls](widgets/raw), [Drop
search](gallery/drop-search).
