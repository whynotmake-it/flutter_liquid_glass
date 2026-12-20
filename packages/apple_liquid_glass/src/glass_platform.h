#import <Foundation/Foundation.h>

#define GLASS_EXPORT __attribute__((visibility("default"))) __attribute__((used))

GLASS_EXPORT int glass_is_main_thread(void);

// The side column's behaviours, named as GlassBarColumnBehavior names them.
typedef NS_ENUM(int64_t, GlassNativeBarColumnBehavior) {
  GlassNativeBarColumnBehaviorAutomatic,
  GlassNativeBarColumnBehaviorDisabled,
};

// iOS only.
GLASS_EXPORT void *glass_controller_of_engine(int64_t identifier);
GLASS_EXPORT void *glass_controller_of_scenes(void);
GLASS_EXPORT void glass_install_hinge(void *view, void *interaction);
GLASS_EXPORT int glass_set_vertical_bar_behavior(void *controller,
                                                 GlassNativeBarColumnBehavior behavior);

// The settings Flutter does not report: 1 on, 0 off, -1 where the platform
// says nothing or Flutter reports it.
GLASS_EXPORT int glass_reduce_motion(void);
GLASS_EXPORT int glass_increase_contrast(void);
GLASS_EXPORT int glass_reduce_transparency(void);
GLASS_EXPORT int glass_show_borders(void);
GLASS_EXPORT int glass_prefers_cross_fade(void);
GLASS_EXPORT int glass_reduce_highlighting(void);
GLASS_EXPORT int glass_prefers_reduced_resource_usage(void);

// Where the Liquid Glass slider stands, from 0 to 1, or -1 where the platform
// says nothing.
GLASS_EXPORT double glass_tint_amount(void);

// Calls changed on the main thread whenever one of the settings may have
// changed, in place of the block given before, which a hot restart leaves
// behind.
GLASS_EXPORT void glass_observe_settings(void (^changed)(void));

// macOS only. Shows the key window's context menu of count titles at x, y,
// in the points of its Flutter view from the top left, and returns once the
// menu closed: the index of the title chosen, or -1.
GLASS_EXPORT int64_t glass_edit_menu_open(double x, double y,
                                          const char *const *titles, int64_t count);

// macOS only. Ends the menu glass_edit_menu_open shows, from inside its loop.
GLASS_EXPORT void glass_edit_menu_cancel(void);

// The system's own commands of an edit menu, named as Flutter's
// ContextMenuButtonType names them; none for an item of the app's.
typedef NS_ENUM(int64_t, GlassNativeEditCommand) {
  GlassNativeEditCommandNone,
  GlassNativeEditCommandCut,
  GlassNativeEditCommandCopy,
  GlassNativeEditCommandPaste,
  GlassNativeEditCommandDelete,
  GlassNativeEditCommandSelectAll,
};

// iOS only. 1 where UIKit has the edit menu glass_edit_menu_present shows
// (iOS 16 on), else 0.
GLASS_EXPORT int glass_edit_menu_available(void);

// iOS only. Shows UIKit's edit menu over view, a Flutter view, pointing at
// the rectangle left, top, width, height in its points: count items in
// order, each the system's own for its command in commands, or for none one
// of the app's titled by its title. Calls event on the main thread with the
// index of the item chosen, and with -1 once UIKit closed the menu on its
// own, after the item chosen. Takes down the menu it showed before without
// its event, and returns the menu's number for glass_edit_menu_move and
// glass_edit_menu_dismiss, or 0 where it cannot show.
GLASS_EXPORT int64_t glass_edit_menu_present(void *view, double left, double top, double width,
                                             double height, const char *const *titles,
                                             const int64_t *commands, int64_t count,
                                             void (^event)(int64_t index));

// iOS only. Points the menu numbered menu at a new rectangle and gives it
// new items, as glass_edit_menu_present takes them; nothing once it closed.
GLASS_EXPORT void glass_edit_menu_move(int64_t menu, double left, double top, double width,
                                       double height, const char *const *titles,
                                       const int64_t *commands, int64_t count);

// iOS only. Takes the menu numbered menu down without its event; nothing
// once it closed.
GLASS_EXPORT void glass_edit_menu_dismiss(int64_t menu);

// The haptics, named as MotionHaptic names them.
typedef NS_ENUM(int64_t, GlassNativeHaptic) {
  GlassNativeHapticSelection,
  GlassNativeHapticLightImpact,
  GlassNativeHapticMediumImpact,
  GlassNativeHapticHeavyImpact,
  GlassNativeHapticSoftImpact,
  GlassNativeHapticRigidImpact,
  GlassNativeHapticSuccess,
  GlassNativeHapticWarning,
  GlassNativeHapticError,
};

// Called on the main thread, as Flutter runs Dart there; elsewhere they hop
// to it.
GLASS_EXPORT void glass_haptic_touch_began(void);
GLASS_EXPORT void glass_haptic_prepare(GlassNativeHaptic haptic);
GLASS_EXPORT void glass_haptic_play(GlassNativeHaptic haptic, double intensity);

// iOS only. Makes the generators for view, a Flutter view, from iOS 17.5 on,
// the form UIKit asks for there: each one attached to the view. Before 17.5,
// and until this is called, they are made for no view.
GLASS_EXPORT void glass_haptic_attach(void *view);

// The keyboard's phases UIKit's notifications tell, named as
// GlassKeyboardPhase names them.
typedef NS_ENUM(int64_t, GlassNativeKeyboardPhase) {
  GlassNativeKeyboardPhaseHidden,
  GlassNativeKeyboardPhaseShowing,
  GlassNativeKeyboardPhaseShown,
  GlassNativeKeyboardPhaseHiding,
};

// iOS only. Calls changed on the main thread for each keyboard notification,
// in place of the block given before: the height the keyboard rests at or
// heads to over the bottom of its screen, in points, the seconds its move
// takes, and its phase.
GLASS_EXPORT void glass_observe_keyboard(void (^changed)(double restHeight,
                                                         double duration,
                                                         GlassNativeKeyboardPhase phase));

// iOS only. The keyboard as a probe riding on its top reads it in the latest
// display frame: its height over the bottom of the view glass_keyboard_track
// measures, in points, how fast that height changes, in points a second, the
// display's frame period in seconds, whether the height changes, and whether
// a finger drags the keyboard down.
typedef struct {
  double height;
  double velocity;
  double period;
  int64_t moving;
  int64_t interactive;
} GlassKeyboardFrame;

// Whether glass_keyboard_track put the probe on, or why it could not.
typedef NS_ENUM(int64_t, GlassNativeKeyboardTrack) {
  GlassNativeKeyboardTrackTracked,
  GlassNativeKeyboardTrackNoInputView,
  GlassNativeKeyboardTrackAccessoryTaken,
};

// iOS only. Puts the probe on Flutter's text input view and measures the
// keyboard over view, a Flutter view; installs nothing where Flutter's text
// input view is not found or has an accessory of its own. Calls moved on the
// main thread, in place of the block given before, when the height starts to
// change or a drag starts or stops moving the keyboard. Also lays a pan on
// view that drags the keyboard down, for a touch that landed at one of the
// points glass_keyboard_dismiss_from gives. Dart calls it when it lays its
// first GlassKeyboardDismissRegion, so an app that lays none patches no
// class; the accessory stays on the class for the process's life.
GLASS_EXPORT GlassNativeKeyboardTrack glass_keyboard_track(void *view, void (^moved)(void));
GLASS_EXPORT const GlassKeyboardFrame *glass_keyboard_frame(void);

// iOS only. Where the touches now down that may drag the keyboard down
// landed on the tracked view, in points as left and top; count points in
// all.
GLASS_EXPORT void glass_keyboard_dismiss_from(const double *points, int64_t count);
