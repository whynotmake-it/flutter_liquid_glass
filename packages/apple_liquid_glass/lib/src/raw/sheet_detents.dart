part of 'sheet.dart';

/// Which ways the detents can step from the one the sheet rests at.
final class _DetentRange(final _SheetViewState sheet)
    implements ValueListenable<AdjustRange> {
  @override
  AdjustRange get value {
    final motion = sheet.widget.sheet.motion;
    final at = motion.indexOfDetent(sheet._detent.value);
    return AdjustRange(
      canIncrease: at >= 0 && at + 1 < motion.heights.length,
      canDecrease: at > 0,
    );
  }

  @override
  void addListener(VoidCallback listener) {
    sheet._detent.addListener(listener);
    sheet._laidOut.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    sheet._detent.removeListener(listener);
    sheet._laidOut.removeListener(listener);
  }
}

/// Tells screen readers the detent the sheet rests at, and the ones a step
/// up and down reach, as the drag handle's value. It reads them when semantics
/// are gathered, so the frame whose resolve phase lays the sheet out
/// already tells them.
class const _DetentValue({
  required final _SheetViewState state,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderDetentValue createRenderObject(BuildContext context) =>
      _RenderDetentValue(
        state,
        GlassLocalizations.of(context),
        Directionality.of(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderDetentValue renderObject,
  ) {
    renderObject.update(
      GlassLocalizations.of(context),
      Directionality.of(context),
    );
  }
}

class _RenderDetentValue(
  // The view's own notifiers, which live as long as the view.
  final _SheetViewState _state,
  var GlassLocalizations _strings,
  var TextDirection _textDirection,
) extends RenderProxyBox {
  late final Listenable _changes = Listenable.merge([
    _state._detent,
    _state._laidOut,
  ]);

  void update(GlassLocalizations strings, TextDirection textDirection) {
    if (identical(strings, _strings) && textDirection == _textDirection) {
      return;
    }
    _strings = strings;
    _textDirection = textDirection;
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _changes.addListener(markNeedsSemanticsUpdate);
  }

  @override
  void detach() {
    _changes.removeListener(markNeedsSemanticsUpdate);
    super.detach();
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.textDirection = _textDirection;
    final motion = _state.widget.sheet.motion;
    final detent = _state._detent.value;
    final at = motion.indexOfDetent(detent);
    if (at < 0) return;
    String name(int i) => _state._detentName(_strings, motion.detentAt(i));
    config.value = _state._detentName(_strings, detent);
    if (at + 1 < motion.heights.length) config.increasedValue = name(at + 1);
    if (at > 0) config.decreasedValue = name(at - 1);
  }
}
