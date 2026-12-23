/// Gestures as pure logic: interactions, their combinations, the handoff of
/// a touch between regions, and time-stamped input events.
///
/// For the author of a control: an `Interaction` (press, tap, long press,
/// drag, follow, secondary click, dwell, and `CommandInteraction` for what
/// only the keyboard and accessibility reach) takes `InteractionInput`s
/// and answers with `InteractionEvent`s, so a gesture is checked by
/// replaying a recording, with no screen. `InputPort` hands a touch from
/// one region to another.
///
/// It promises one way to stamp an event with its time, and that keyboard
/// and accessibility commands (`ActivateInput`, the value commands of
/// `AdjustInput`, the keyboard's request for a context menu,
/// `ContextMenuInput`, the accessibility long press and dismiss,
/// `LongPressInput` and `DismissInput`), the secondary button and the
/// scroll wheel (`PointerScrollInput`) arrive on the same path as touches.
///
/// It never knows about widgets, focus or semantics, and imports neither
/// widgets nor rendering.
library;

export '../src/motion/input/command_interaction.dart' show CommandInteraction;
export '../src/motion/input/drag_interaction.dart'
    show DragInteraction, DragInteractionDetails;
export '../src/motion/input/dwell_interaction.dart' show DwellInteraction;
export '../src/motion/input/follow.dart'
    show FollowInteraction, PointerFollower;
export '../src/motion/input/interaction.dart' show InputKind, Interaction;
export '../src/motion/input/interaction_event.dart'
    show
        ActivationEvent,
        InteractionEvent,
        InteractionUpdate,
        InteractionVerdict,
        LongPressArmEvent,
        LongPressStartEvent,
        ScrubChangeEvent;
export '../src/motion/input/interaction_input.dart'
    show
        ActivateInput,
        AdjustInput,
        ContextMenuInput,
        DismissInput,
        InteractionInput,
        LongPressInput,
        PointerAcceptedInput,
        PointerCancelInput,
        PointerDownInput,
        PointerHoverInput,
        PointerMoveInput,
        PointerScrollInput,
        PointerUpInput,
        ReadingMirror,
        TouchInput;
export '../src/motion/input/interaction_session.dart'
    show InteractionSession, SessionOutput;
export '../src/motion/input/interaction_values.dart'
    show InputSource, InteractionRole, PointerCancelReason, ValueCommand;
export '../src/motion/input/long_press_interaction.dart'
    show LongPressInteraction;
export '../src/motion/input/pan_velocity.dart' show PanVelocityTracker;
export '../src/motion/input/port.dart' show InputPort;
export '../src/motion/input/press_interaction.dart' show PressInteraction;
export '../src/motion/input/press_reach.dart' show PressReach;
export '../src/motion/input/secondary_click_interaction.dart'
    show SecondaryClickInteraction;
export '../src/motion/input/tap_interaction.dart' show TapInteraction;
export '../src/motion/input/travel_limit.dart' show TravelLimit;
