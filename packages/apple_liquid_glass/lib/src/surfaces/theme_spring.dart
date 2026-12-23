import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/src/motion_laws/theme_change_motion.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// [child] under [data], which moves to a new theme by a
/// [ThemeChangeMotion] on [spring].
@internal
class const GlassThemeSpring({
  required final GlassThemeData data,
  required final Spring spring,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<GlassThemeSpring> createState() => _GlassThemeSpringState();
}

class _GlassThemeSpringState() extends State<GlassThemeSpring> {
  late final _motion = ThemeChangeMotion(clock: MotionClockScope.of(context));
  late final _progress = _motion.select((m) => m.progress);
  late GlassThemeData _from = widget.data;

  GlassThemeData get _shown =>
      GlassThemeData.lerp(_from, widget.data, _motion.progress);

  @override
  void didUpdateWidget(GlassThemeSpring oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data == widget.data) return;
    _from = GlassThemeData.lerp(_from, oldWidget.data, _motion.progress);
    _motion.change(_motion.clock.now, widget.spring);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _motion,
    child: ListenableBuilder(
      listenable: _progress,
      builder: (context, child) => GlassTheme(data: _shown, child: child!),
      child: widget.child,
    ),
  );
}
