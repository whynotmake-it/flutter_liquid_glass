part of 'tab_bar.dart';

class const _TabContent({
  required final GlassTabDestination destination,
  required final GlassTabBarMetrics metrics,
  required final GlassTabBarStyle look,
  required final Set<WidgetState> states,
  required final MotionSelection<double>? morph,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = StateColors(context, states)(look.foregroundColor);
    final selected = states.contains(WidgetState.selected);
    final badge = destination.badge;
    final scale = GlassTextScale.fixed(context, followsBoldText: false);
    final content = scale.apply(
      _TabItem(
        morph: morph,
        titleGoneAt: selected ? TabBarMinimizeMotion.lensGoneAt : null,
        circleBadge: selected,
        metrics: metrics,
        children: [
          IconTheme.merge(
            data: IconThemeData(color: color, size: metrics.glyphSize),
            child: selected
                ? destination.selectedIcon ?? destination.icon
                : destination.icon,
          ),
          DefaultTextStyle.merge(
            style: scale.resolve(
              look.textStyle!.resolve(states)!.copyWith(color: color),
            ),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            child: _TabTitle(scale: scale, child: destination.label),
          ),
          ?badge,
        ],
      ),
    );
    return GlassHighlightPaint.held(
      heldStates: states,
      focusColor: look.focusColor,
      hoverColor: look.hoverColor,
      inside: true,
      wash: true,
      child: SizedBox.expand(child: Center(child: content)),
    );
  }
}
