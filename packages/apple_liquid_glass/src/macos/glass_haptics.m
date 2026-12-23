#import <AppKit/AppKit.h>

#import "glass_platform.h"

// The Force Touch trackpad plays only while a finger rests on it, so a
// gesture made with a mouse feels nothing. AppKit has three patterns: a
// selection plays alignment, every impact and notification the generic one.
void glass_haptic_touch_began(void) {}

void glass_haptic_prepare(GlassNativeHaptic haptic) {}

void glass_haptic_play(GlassNativeHaptic haptic, double intensity) {
  NSHapticFeedbackPattern pattern = haptic == GlassNativeHapticSelection
                                        ? NSHapticFeedbackPatternAlignment
                                        : NSHapticFeedbackPatternGeneric;
  void (^play)(void) = ^{
    [NSHapticFeedbackManager.defaultPerformer
        performFeedbackPattern:pattern
               performanceTime:NSHapticFeedbackPerformanceTimeNow];
  };
  if (NSThread.isMainThread) {
    play();
  } else {
    dispatch_async(dispatch_get_main_queue(), play);
  }
}
