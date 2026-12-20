part of 'list.dart';

class const _Chevron({
  required final Color color,
  // The box at the text size.
  required final Size size,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: size,
    painter: _Scaled(
      _DisclosureChevronPainter(
        color: color,
        mirrored: context.isRightToLeft,
      ),
      base: _Metrics.chevronSize,
    ),
  );
}

/// [painter], drawn for a [base] box, scaled uniformly to the box it is
/// given by its height and centered across it.
class const _Scaled(final CustomPainter painter, {required final Size base})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / base.height;
    if (k == 1) return painter.paint(canvas, size);
    canvas.save();
    canvas.translate((size.width - base.width * k) / 2, 0);
    canvas.scale(k);
    painter.paint(canvas, base);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Scaled oldDelegate) =>
      oldDelegate.base != base || painter.shouldRepaint(oldDelegate.painter);
}

class const _DisclosureChevronPainter({
  required final Color color,
  required final bool mirrored,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    double x(double v) => mirrored ? size.width - v : v;
    final path = Path();
    path.moveTo(x(3.64), 1.97);
    path.lineTo(x(8.7), 7);
    path.lineTo(x(3.64), 12.03);
    final paint = Paint();
    paint.color = color;
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 1.93;
    paint.strokeCap = StrokeCap.round;
    paint.strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_DisclosureChevronPainter oldDelegate) =>
      color != oldDelegate.color || mirrored != oldDelegate.mirrored;
}

/// The chevron of an outline row's disclosure button, centered in the
/// button and turned a quarter toward pointing down by [turn].
class const _OutlineChevron({
  required final ValueListenable<double> turn,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(_Metrics.outlineSize),
    painter: _OutlineChevronPainter(
      turn: turn,
      color: color,
      mirrored: context.isRightToLeft,
    ),
  );
}

class _OutlineChevronPainter({
  required final ValueListenable<double> turn,
  required final Color color,
  required final bool mirrored,
}) extends CustomPainter {
  this : super(repaint: turn);

  @override
  void paint(Canvas canvas, Size size) {
    const box = _Metrics.chevronSize;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate((mirrored ? -1 : 1) * turn.value * math.pi / 2);
    canvas.translate(-box.width / 2, -box.height / 2);
    _DisclosureChevronPainter(
      color: color,
      mirrored: mirrored,
    ).paint(canvas, box);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OutlineChevronPainter oldDelegate) =>
      turn != oldDelegate.turn ||
      color != oldDelegate.color ||
      mirrored != oldDelegate.mirrored;
}

/// A checkmark or an info button in its measured box, its ink and strokes
/// those of UIKit's symbol in that configuration (a 30x render, list
/// passport); where the strokes turn is drawn by eye.
class _Glyph extends StatelessWidget {
  _Glyph.checkmark(Color color, {this.size = _Metrics.checkmarkSize})
    : painter = _Scaled(_CheckPainter(color), base: _Metrics.checkmarkSize);

  _Glyph.info(Color color)
    : painter = _InfoPainter(color),
      size = const Size.square(_Metrics.infoSize);

  final CustomPainter painter;
  final Size size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: painter);
}

class const _CheckPainter(final Color color) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    path.moveTo(3.15, 9.4);
    path.lineTo(7.38, 14.85);
    path.lineTo(15.85, 2.48);
    final paint = Paint();
    paint.color = color;
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 2.3;
    paint.strokeCap = StrokeCap.round;
    paint.strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) => color != oldDelegate.color;
}

class const _InfoPainter(final Color color) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const ink = 21.67;
    const line = 1.53;
    const radius = (ink - line) / 2;
    final ring = Paint();
    ring.color = color;
    ring.style = PaintingStyle.stroke;
    ring.strokeWidth = line;
    canvas.drawCircle(center, radius, ring);
    final mark = Paint();
    mark.color = color;
    canvas.drawCircle(center.translate(0, -radius * 0.5), 1.3, mark);
    const stem = 1.43;
    const foot = 6.6;
    const top = -2.1;
    const bottom = top + 7.83;
    canvas.drawRect(
      const Rect.fromLTRB(-stem / 2, top, stem / 2, bottom).shift(center),
      mark,
    );
    canvas.drawRect(
      const Rect.fromLTRB(
        -foot / 2,
        bottom - stem,
        foot / 2,
        bottom,
      ).shift(center),
      mark,
    );
  }

  @override
  bool shouldRepaint(_InfoPainter oldDelegate) => color != oldDelegate.color;
}

/// A row's edit control over the first 60 points of its leading side: the
/// delete or insert disc, which takes a tap, or the selection ring.
class const _EditMark({
  required final _EditKind kind,
  required final bool picked,
  final VoidCallback? onPressed,
  final WidgetStatesController? statesController,
  final FocusNode? focusNode,
}) extends StatefulWidget {
  @override
  State<_EditMark> createState() => _EditMarkState();
}

class _EditMarkState() extends State<_EditMark> {
  late final _tap = TapInteraction(onTap: (_) => widget.onPressed?.call());
  late final List<Interaction> _interactions = [_tap];

  @override
  Widget build(BuildContext context) {
    final mark = Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: _Metrics.editMarkStart,
        ),
        child: switch (widget.kind) {
          _EditKind.delete => const GlassListRowMark.delete(),
          _EditKind.insert => const GlassListRowMark.insert(),
          _EditKind.select => GlassListRowMark.multiselect(
            selected: widget.picked,
          ),
        },
      ),
    );
    if (widget.kind == _EditKind.select) return ExcludeSemantics(child: mark);
    final strings = GlassLocalizations.of(context);
    return InputRegion(
      interactions: _interactions,
      enabled: widget.onPressed != null,
      statesController: widget.statesController,
      focusNode: widget.focusNode,
      semantics: SemanticsProperties(
        label: widget.kind == _EditKind.delete
            ? strings.deleteLabel
            : strings.insertLabel,
        button: true,
      ),
      child: mark,
    );
  }
}

class const _EditMarkPainter({
  required final _EditKind kind,
  required final bool picked,
  required final Color fill,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(const Offset(0, 1));
    const radius = _Metrics.editMarkCircle / 2;
    final disc = Paint()..color = fill;
    if (kind == _EditKind.select && !picked) {
      canvas.drawCircle(
        center,
        radius - 0.665,
        disc
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.33,
      );
      return;
    }
    canvas.drawCircle(center, radius, disc);
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final bar = Rect.fromCenter(center: center, width: 9.67, height: 1.33);
    switch (kind) {
      case _EditKind.delete:
        canvas.drawRect(bar, white);
      case _EditKind.insert:
        canvas.drawRect(bar, white);
        canvas.drawRect(
          Rect.fromCenter(center: center, width: 1.33, height: 9.67),
          white,
        );
      case _EditKind.select:
        final path = Path()
          ..moveTo(center.dx - 4.5, center.dy + 0.2)
          ..lineTo(center.dx - 1.5, center.dy + 3.2)
          ..lineTo(center.dx + 4.6, center.dy - 3.6);
        canvas.drawPath(
          path,
          white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
    }
  }

  @override
  bool shouldRepaint(_EditMarkPainter oldDelegate) =>
      kind != oldDelegate.kind ||
      picked != oldDelegate.picked ||
      fill != oldDelegate.fill;
}

/// UIKit's reorder control in the first 27 points of its region: three
/// lines 20.67 long and 1.33 thick, 4.67 apart, centered on the row (list
/// API passport, simulator pixels).
class const _Grip({required final Color color}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: GlassListRowMark.reorder(color: color),
    ),
  );
}

class const _GripPainter(final Color color) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const inset = 3.0;
    const thickness = 1.33;
    for (final dy in const [-4.67, 0.0, 4.67]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: size.center(Offset(0, dy)),
            width: size.width - 2 * inset,
            height: thickness,
          ),
          const Radius.circular(thickness / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GripPainter oldDelegate) => color != oldDelegate.color;
}

enum _MarkKind() {
  chevron,
  checkmark,
  info,
  outlineDisclosure,
  delete,
  insert,
  multiselect,
  reorder,
}

/// A mark of a glass list row, a part of its look a raw list row's builder may
/// keep, drawn by the painter the row draws it with: the disclosure chevron,
/// the checkmark or the info button's glyph in [color], in the box the row
/// gives it at the text size around it (the chevron and the checkmark grow
/// with the text, the info glyph keeps its 25.67 points); the outline
/// chevron in its 44 point button; the edit controls in their 22.67 point
/// box; the reorder grip.
///
/// The marks take no input: the row puts its own input around them, and an
/// app's builder puts its own.
///
/// The chevrons point to the trailing side.
///
/// Measured on the iOS 27.2 simulator (lists passport, "Accessory glyphs,
/// outline rows and expand animation").
///
/// See also:
///
///  * [RawGlassListRow], whose builders may keep it.
///  * [GlassListRow], which draws it.
///  * [GlassListAccessory], the accessories it stands for.
class GlassListRowMark extends StatelessWidget {
  /// The disclosure chevron.
  const GlassListRowMark.chevron({required Color this.color, super.key})
    : _kind = _MarkKind.chevron,
      turn = null,
      selected = false;

  /// The checkmark of a checked row.
  const GlassListRowMark.checkmark({required Color this.color, super.key})
    : _kind = _MarkKind.checkmark,
      turn = null,
      selected = false;

  /// The glyph of the info button ([RawGlassListRow.infoBuilder]).
  const GlassListRowMark.info({required Color this.color, super.key})
    : _kind = _MarkKind.info,
      turn = null,
      selected = false;

  /// The chevron of an outline row's disclosure button, centered in its 44
  /// point box and turned a quarter toward pointing down by [turn] (0 to 1).
  const GlassListRowMark.outlineDisclosure({
    required Color this.color,
    required ValueListenable<double> this.turn,
    super.key,
  }) : _kind = _MarkKind.outlineDisclosure,
       selected = false;

  /// The red disc with a white bar of a row in editing that deletes, in
  /// [color] or the system red.
  const GlassListRowMark.delete({this.color, super.key})
    : _kind = _MarkKind.delete,
      turn = null,
      selected = false;

  /// The green disc with a white plus of a row in editing that inserts, in
  /// [color] or the system green.
  const GlassListRowMark.insert({this.color, super.key})
    : _kind = _MarkKind.insert,
      turn = null,
      selected = false;

  /// The selection circle of a row in a list that edits and selects: a ring
  /// in [color] or the tertiary label color, or while [selected] a disc in
  /// [color] or the theme's tint with a white checkmark.
  const GlassListRowMark.multiselect({
    required this.selected,
    this.color,
    super.key,
  }) : _kind = _MarkKind.multiselect,
       turn = null;

  /// The reorder grip: three lines 20.67 long and 1.33 thick, 4.67 apart,
  /// in [color].
  const GlassListRowMark.reorder({required Color this.color, super.key})
    : _kind = _MarkKind.reorder,
      turn = null,
      selected = false;

  /// The mark's color; for an edit control, null takes its system color.
  final Color? color;

  /// How far an outline chevron has turned toward pointing down, 0 to 1.
  final ValueListenable<double>? turn;

  /// Whether a selection circle shows its row selected.
  final bool selected;

  final _MarkKind _kind;

  Widget _edit(BuildContext context, _EditKind kind, Color fill) => CustomPaint(
    size: const Size.square(_Metrics.editMarkBox),
    painter: _EditMarkPainter(
      kind: kind,
      picked: selected,
      fill: GlassDynamicColor.resolve(fill, context),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final glyphs = _Metrics.marksAt(
      GlassTextRole.body.sizeFor(GlassTextScale.of(context).scaler),
    );
    return switch (_kind) {
      _MarkKind.chevron => _Chevron(color: color!, size: glyphs.chevron),
      _MarkKind.checkmark => _Glyph.checkmark(color!, size: glyphs.checkmark),
      _MarkKind.info => _Glyph.info(color!),
      _MarkKind.outlineDisclosure => _OutlineChevron(
        turn: turn!,
        color: color!,
      ),
      _MarkKind.delete => _edit(
        context,
        _EditKind.delete,
        color ?? GlassColors.systemRed,
      ),
      _MarkKind.insert => _edit(
        context,
        _EditKind.insert,
        color ?? GlassColors.systemGreen,
      ),
      _MarkKind.multiselect => _edit(
        context,
        _EditKind.select,
        color ??
            (selected ? GlassTheme.tintOf(context) : GlassColors.tertiaryLabel),
      ),
      _MarkKind.reorder => CustomPaint(
        size: const Size(_Metrics.gripWidth, 15),
        painter: _GripPainter(GlassDynamicColor.resolve(color!, context)),
      ),
    };
  }
}
