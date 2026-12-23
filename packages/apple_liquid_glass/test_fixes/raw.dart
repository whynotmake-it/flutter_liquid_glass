import 'package:apple_liquid_glass/raw.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

Widget slider(RawGlassSlider child) {
  return SizedBox(height: RawGlassSlider.height, child: child);
}

Size switchSize(RawGlassSwitch control) => RawGlassSwitch.size;

Size stepperSize(RawGlassStepper control) => RawGlassStepper.iosSize;

Object? wheelStates(GlassWheelSelectionDetails details) => details.states;

GlassWheelSelectionDetails wheelDetails(
  ValueListenable<Set<WidgetState>> states,
) => GlassWheelSelectionDetails(states: states);

Widget popover(RawGlassPopover shown, Widget child) => RawGlassPopover(
  anchor: shown.anchor,
  motion: shown.motion,
  glass: (context, details) => const SizedBox.expand(),
  child: child,
);

GlassPopoverGlassBuilder popoverGlass(RawGlassPopover popover) => popover.glass;

Widget datePickerDay(BuildContext context, GlassDatePickerDay day) =>
    Text('${day.date.day}');

Widget datePickerWeekday(
  BuildContext context,
  GlassDatePickerWeekday weekday,
) => Text(weekday.label);

Widget datePickerTitle(BuildContext context, GlassDatePickerTitle title) =>
    Text(title.text);

Object? datePickerArrow(GlassDatePickerArrow arrow) => arrow.next;

Object? datePickerMonthYear(GlassDatePickerMonthYear details) => details.month;

Object wheelRows(GlassWheelRowBuilder rowBuilder) => rowBuilder;

bool sheetDragHandleShown(RawGlassSheetGrabberDetails details) => details.shown;

Widget rawSheet(RawGlassSheet sheet, RawGlassSheetGrabberBuilder handle) =>
    RawGlassSheet(
      motion: sheet.motion,
      detents: sheet.detents,
      builder: sheet.builder,
      canDismiss: sheet.canDismiss,
      onDismiss: sheet.onDismiss,
      dismissing: sheet.dismissing,
      background: sheet.background,
      grabber: handle,
    );

Object? sheetDragHandle(RawGlassSheet sheet) => sheet.grabber;

Object? sheetStance(RawGlassSheetBackgroundDetails details) =>
    RawGlassSheetBackgroundDetails(
      frame: details.frame,
      fill: details.fill,
      placement: details.placement,
    );

Widget rawSwipeRow(Widget row) => RawGlassSwipeActions(
  trailing: const [],
  actionBuilder: (context, details) => const SizedBox(),
  fullSwipe: false,
  child: row,
);

bool rawSwipesFully(RawGlassSwipeActions actions) => actions.fullSwipe;

Widget rawRepeatingButton(VoidCallback onPressed) => RawGlassButton(
  onPressed: onPressed,
  repeats: true,
  builder: (context, details) => details.label,
  child: const SizedBox(),
);

bool rawButtonRepeats(RawGlassButton button) => button.repeats;

Widget rawStepper(double value) => RawGlassStepper(
  value: value,
  onChanged: null,
  decrementLabel: 'Less',
  incrementLabel: 'More',
  builder: (context, details) => const SizedBox(),
);

Widget rawCustomStepper() => RawGlassStepper.custom(
  onIncrement: null,
  onDecrement: null,
  decrementLabel: 'Back',
  incrementLabel: 'Next',
  builder: (context, details) => const SizedBox(),
);

String? rawStepperLabel(RawGlassStepper stepper) =>
    stepper.incrementLabel ?? stepper.decrementLabel;

Object? sheetCapsule(BuildContext context) => GlassSheet.capsuleOf(context);

Object? listRowId(BuildContext context) => RawGlassList.idOf(context);
