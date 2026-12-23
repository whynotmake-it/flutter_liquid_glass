#import <UIKit/UIKit.h>

#import "../glass_platform.h"

static NSArray<id<NSObject>> *glassKeyboardObservers;

void glass_observe_keyboard(void (^changed)(double, double, GlassNativeKeyboardPhase)) {
  NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
  for (id<NSObject> observer in glassKeyboardObservers) [center removeObserver:observer];
  // The phase each notification starts; a frame change keeps the last one.
  NSDictionary<NSNotificationName, NSNumber *> *phases = @{
    UIKeyboardWillShowNotification : @(GlassNativeKeyboardPhaseShowing),
    UIKeyboardDidShowNotification : @(GlassNativeKeyboardPhaseShown),
    UIKeyboardWillHideNotification : @(GlassNativeKeyboardPhaseHiding),
    UIKeyboardDidHideNotification : @(GlassNativeKeyboardPhaseHidden),
  };
  NSArray<NSNotificationName> *names =
      [phases.allKeys arrayByAddingObject:UIKeyboardWillChangeFrameNotification];
  __block GlassNativeKeyboardPhase phase = GlassNativeKeyboardPhaseHidden;
  NSMutableArray<id<NSObject>> *observers = [NSMutableArray array];
  for (NSNotificationName name in names) {
    NSNumber *starts = phases[name];
    [observers addObject:[center addObserverForName:name
                                             object:nil
                                              queue:NSOperationQueue.mainQueue
                                         usingBlock:^(NSNotification *note) {
                                           if (starts != nil) phase = starts.longLongValue;
                                           NSDictionary *info = note.userInfo;
                                           CGRect end =
                                               [info[UIKeyboardFrameEndUserInfoKey] CGRectValue];
                                           double duration =
                                               [info[UIKeyboardAnimationDurationUserInfoKey]
                                                   doubleValue];
                                           // Since iOS 16 the notification's object is the
                                           // keyboard's screen, whose coordinates the end
                                           // frame is in.
                                           CGFloat bottom =
                                               [note.object isKindOfClass:UIScreen.class]
                                                   ? ((UIScreen *)note.object).bounds.size.height
                                                   : end.origin.y + end.size.height;
                                           BOOL away =
                                               phase == GlassNativeKeyboardPhaseHidden ||
                                               phase == GlassNativeKeyboardPhaseHiding;
                                           double rest =
                                               away ? 0 : MAX(0, bottom - end.origin.y);
                                           changed(rest, duration, phase);
                                         }]];
  }
  glassKeyboardObservers = observers;
}
