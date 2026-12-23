import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';

Widget field(Widget child) {
  return Container(
    height: GlassTextField.height,
    padding: EdgeInsets.symmetric(horizontal: GlassTextField.textInset),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(GlassTextField.radius),
    ),
    child: child,
  );
}

Widget switchTrack(Widget knob) {
  return SizedBox.fromSize(
    size: RawGlassSwitch.size,
    child: Padding(
      padding: EdgeInsets.all(SwitchMotion.inset),
      child: knob,
    ),
  );
}

Size switchKnob({required bool lifted}) =>
    lifted ? SwitchMotion.liftedKnobSize : SwitchMotion.knobSize;

double switchWidth() => SwitchMotion.trackSize.width;

Widget sliderTrack(double width, int ticks) {
  return SizedBox(
    width: width,
    height: RawGlassSlider.height,
    child: Stack(
      children: [
        for (final x in SliderMotion.tickCentersFor(width, ticks))
          Positioned(
            left: x - RawGlassSlider.tickSize / 2,
            top: SliderMotion.tickOffset,
            width: SliderMotion.tickSize,
            height: SliderMotion.tickSize,
            child: const ColoredBox(color: Color(0xFF8E8E93)),
          ),
      ],
    ),
  );
}

double sliderTrackHeight({required bool thumbless}) =>
    thumbless ? SliderMotion.thumblessTrackHeight : SliderMotion.trackHeight;

Size sliderThumb({required bool lifted}) =>
    lifted ? SliderMotion.liftedThumbSize : SliderMotion.thumbSize;

double firstTick() => SliderMotion.tickInset;

double segmentWidth(double label) => label + 2 * SelectorGeometry.segmentedPadding;

EdgeInsets segmentedInsets() => EdgeInsets.all(SelectorGeometry.segmentedInset);

double segmentedHeight() => SelectorGeometry.segmentedHeight;

double sliderProjection() => SliderMotion.tickProjection;

double tabBarHeight({required bool wide}) =>
    wide ? TabBarMetrics.wide.height : TabBarMetrics.compact.height;

Widget themedApp(Widget app) =>
    GlassScope(data: const GlassThemeData(fontFamily: 'Inter'), child: app);

GlassBarItem done(VoidCallback onDone) =>
    GlassBarProminentButton(label: const Text('Done'), onPressed: onDone);

Widget plantRow(String name) => GlassListRow(title: Text(name), value: name);

Widget ownCard(Widget control) =>
    GlassSolidBackdrop(color: const Color(0xFF2C2C2E), child: control);

PopoverShape popoverShape(Rect content) => PopoverShape(
  content: content,
  direction: PopoverArrowDirection.up,
  arrowCenter: content.center.dx,
  cornerRadius: 34,
);

bool pointsUp(PopoverShape shape) =>
    shape.direction == PopoverArrowDirection.up;

PopoverPlacement placeBelow(Rect source, Size screen) => placePopover(
  size: const Size(240, 200),
  source: source,
  screen: screen,
  permitted: const {PopoverArrowDirection.up},
);

String sheetLabel(GlassLocalizations strings) => strings.sheetGrabberLabel;

void tapSheet(SheetMotion motion) => motion.tapGrabber(0);

double sheetHitHeight() => SheetMotion.grabberHitHeight;

SheetLayout sheetLayout(Rect frame) => SheetLayout(
  size: Size.zero,
  detents: [GlassSheetDetent.large],
  selected: GlassSheetDetent.large,
  placement: SheetPlacement.at(frame),
);

SheetPlacement sheetStance(SheetLayout layout) => layout.placement;

List<SheetPlacement> sheetStances(Rect frame) => [
  SheetPlacement.edgeAttached(),
  SheetPlacement.fullScreen(),
  SheetPlacement.form(frame),
  SheetPlacement.of(
    window: Size.zero,
    padding: EdgeInsets.zero,
    viewPadding: EdgeInsets.zero,
    regularWidth: true,
    regularHeight: true,
    phone: false,
  ),
];

Rect formCard(Size window) => SheetPlacement.formFrame(
  window,
  EdgeInsets.zero,
  SheetPlacement.formSize(window.longestSide),
);

SwipeActionsMotion swipeMotion() => SwipeActionsMotion()..fullSwipe = false;

bool motionSwipesFully(SwipeActionsMotion motion) => motion.fullSwipe;

EdgeInsets overlayInsets(BuildContext context) =>
    GlassMediaQueryData.overlayPaddingOf(context) +
    GlassMediaQueryData.paddingAboveKeyboardOf(context);

Rect? hingeBand(BuildContext context) =>
    GlassMediaQueryData.verticalBandOf(context);

Widget switchThumb(GlassSwitchDetails details) =>
    GlassSwitchKnob(details: details);

Size switchThumbSize({required bool lifted}) =>
    lifted ? GlassSwitchMetrics.ios.liftedKnobSize : GlassSwitchMetrics.ios.knobSize;

GlassSwitchMetrics bigSwitch() => GlassSwitchMetrics(
  trackSize: const Size(126, 56),
  inset: 4,
  knobSize: const Size(74, 48),
  liftedKnobSize: const Size(116, 76.66),
);

GlassSwitchMetrics wideThumb(GlassSwitchMetrics metrics) =>
    metrics.copyWith(knobSize: const Size(40, 24), liftedKnobSize: const Size(60, 38));

double switchThumbAt(SwitchMotion motion) => motion.knob;

GlassLens switchLens() => GlassLens.knob();

GlassLens sliderLens() => GlassLens.thumb();

Object? stackHost(BuildContext context) =>
    GlassPresentationBoundary.stackHostOf(context);

Widget defaultIndicator(ScrollController controller, Widget child) =>
    GlassScrollIndicator(controller: controller, style: GlassScrollIndicatorStyle.automatic, child: child);

GlassScrollIndicatorStyle indicatorShade(GlassScrollIndicator indicator) => indicator.style;

Color indicatorColor(Brightness brightness) =>
    ScrollIndicatorMotion.colorForStyle(GlassScrollIndicatorStyle.automatic, brightness);

void resetIndicator(RenderGlassScrollIndicator render) {
  if (render.style != GlassScrollIndicatorStyle.automatic) render.style = GlassScrollIndicatorStyle.automatic;
}

RenderGlassScrollIndicator indicatorRender(ScrollController controller) => RenderGlassScrollIndicator(
  controller: controller,
  motion: ScrollIndicatorMotion(),
  axis: Axis.vertical,
  insets: EdgeInsets.zero,
  displayCorners: BorderRadius.zero,
  style: GlassScrollIndicatorStyle.automatic,
  brightness: Brightness.light,
  textDirection: TextDirection.ltr,
  luma: null,
  flashTrigger: null,
  following: true,
);

Set<PopoverArrowDirection> popoverSides() => PopoverArrowDirection.any;

MenuMetrics menuMetrics() => MenuMetrics.standard;
